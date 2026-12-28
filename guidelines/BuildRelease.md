# Build release guidelines — versioning, SBOM and licence compliance

Release versioning, SBOM generation and licence compliance, cut from `guidelines/Build.md` and keeping
their section numbers. Read beside `guidelines/Build.md`.

## 5. Release versioning

- **Rule: `./gradlew release` generates the `versionName` and bumps the `versionCode`.** It generates
  `versionName` as `<yyyy>-<MM>-<dd>-<N>` (4-digit year, zero-padded month/day, running number `N` without
  leading zeros), increments `versionCode` by one, then runs `:app:bundleMobileRelease` and
  `:app:bundleAutomotiveRelease`.
- **Rule: the release version state is machine-local and release refuses a missing or future-dated one.**
  Version state lives in `app/release-version.properties` (**gitignored**,
  machine-local — keep it on the release machine): `lastDate`,
  `runningNumber`, `versionCode`, `lastVersionName`. Same day → `N+1`; new day
  → `N` resets to 1; `versionCode` starts at 20. `release` **fails fast** if the
  file is missing or its `lastDate` is in the future (a silent reset would emit
  a duplicate `versionName` or a `versionCode` at/below the published one, which
  Play rejects). **Rule: Play's dedup key is the `versionCode`, not the `versionName`** — a
  date-`-N` name can repeat across days, but every uploaded AAB needs a
  versionCode strictly greater than every published one (incl. AABs built from
  stale state). If the state lags reality (release published elsewhere), set
  the values to the last published ones before running `release`.
- **Rule: only the `release` task bumps the version.** The bump happens at configuration time, gated on the
  `release` task being requested — every other build uses the fixed fallback `1.0.0`/`19` and never touches
  the state file. Direct `bundleRelease` without `release` reuses the last persisted values (single release
  machine assumed).
- **Rule: a release AAB is signed when `app/release.keystore` is present**; absent → a warning is logged and
  the unsigned AAB is still produced.
- **Rule: each release variant is uploaded to its own Play track.** Outputs:
  `app/build/outputs/bundle/mobileRelease/app-mobile-release.aab` (phone + Android Auto) and
  `app/build/outputs/bundle/automotiveRelease/app-automotive-release.aab` (AAOS).
- Each release variant also emits a CycloneDX SBOM next to its AAB; see
  §8 SBOM generation.
- **Rule: `release` refuses a bundle whose packaged DEX exceeds Play's 10,000,000-byte threshold.**
  `checkDexSizeMobileRelease` and `checkDexSizeAutomotiveRelease` (`buildSrc` `CheckReleaseDexSize` /
  `DexSizeGate`) sum the uncompressed `*.dex` entries of each AAB after bundle assembly, report the
  measured byte count per flavor, and fail when a total exceeds 10,000,000 bytes or the bundle has no
  `.dex` entry; both are dependencies of `release` (spec `release-dex-requirement`). Measured baseline
  (2026-12-23): each release AAB carries one `base/dex/classes.dex` of 4,072,676 bytes (~3.88 MiB), under
  the threshold.

## 8. SBOM generation (CycloneDX)

Every build variant can produce a CycloneDX JSON SBOM covering the JVM
Gradle dependency graph, the native vcpkg dependency tree, and the
libosmscout submodule. Format: CycloneDX 1.7 JSON.

**Tasks** (group `sbom`, defined in `app/build.gradle.kts`):

| Task | Produces |
|---|---|
| `:app:generateSbomMobileDebug` / `...MobileRelease` / `...AutomotiveRelease` | full merged SBOM, `app/build/outputs/sbom/<variant>/bom.json` |
| `:app:generateSbomJvm<Variant>` | JVM section, `.../jvm-bom.json` (plugin direct task, `includeConfigs=<variant>RuntimeClasspath`, tests excluded) |
| `:app:mergeNativeSbom` | native section, `app/build/outputs/sbom/native/native-bom.json` (shared by all variants) |
| `:app:downloadSbomCli` | cached `cyclonedx-cli` binary under `app/build/cyclonedx-cli/` (pinned `0.33.1`, one-time download) |

**Wiring**: `./gradlew release` runs both release-variant SBOM tasks, so each
AAB has a sibling `bom.json` carrying the release `versionName`. CI
(`.github/workflows/build.yml`) generates the `mobileDebug` SBOM after the APK
build and uploads it as the `naviveylin-sbom` artifact. SBOM tasks only read
the release version state — they never bump it (versioning behavior of §5 is
untouched).

**Composition**: JVM section comes from the `org.cyclonedx.bom` 3.4.1 plugin
(direct task per variant, `schemaVersion` 1.7). Native section: vcpkg ships a
per-package SPDX SBOM (`vcpkg/installed/<triplet>/share/<port>/vcpkg.spdx.json`);
the port list is read from `vcpkg/installed/vcpkg/status` (Architecture
filtered; vcpkg-* tool ports and the intentionally-not-installed
`libosmscout` port are excluded). Each SPDX file is converted to CDX with
`cyclonedx convert`, template-URL external references (vcpkg source-origin
heuristics like `${VERSION_MAJOR_MINOR}` — invalid URIs) are stripped, and
only real `pkg:vcpkg/` components are kept, deduplicated by
group+name+version across the three triplets (arm64 / arm-neon / x64 share the
same software). The final merge combines JVM + native via the core-java model
and records the submodule SHA (`git rev-parse HEAD` of
`app/src/main/cpp/libosmscout`) as a `libosmscout` component. The root
component (`metadata.component`) is the application itself, stamped at the
build version **with the application license** (`GPL-3.0-or-later`, the same
`FIRST_PARTY_LICENSE_REF` constant the first-party components resolve
through). Every output passes `cyclonedx validate` inside the task.

**Known cyclonedx-cli quirks** (handled in the Gradle code — do not
re-introduce): `--input-files` must be repeated per file (a single
space-joined argument crashes with a .NET `PathTooLongException`), and
`merge` concatenates without deduplicating components.

**Troubleshooting**: an SBOM task fails with `Missing SBOM data for vcpkg
package ...` when an installed package predates vcpkg SBOM support (binary
cache content built by an older vcpkg or restored from cache without the
SPDX file). Rebuild the named package, e.g.:

```bash
VCPKG_BINARY_SOURCES=clear ./vcpkg/vcpkg install gettext:arm64-android --recurse \
  --overlay-ports=vcpkg-overlays --overlay-triplets=vcpkg-overlays/triplets
```

(with `ANDROID_SDK_ROOT`/`ANDROID_NDK_HOME` set as in `setup-vcpkg.sh`) and
re-run; the task names the exact missing file.

## 9. License compliance

The SBOM also carries license data, and that data is what the app shows and
what the gate enforces. Three pieces fit together:

| Piece | Where | Purpose |
|---|---|---|
| Curated data | `licenses/native-license-map.json`, `licenses/license-policy.json`, `licenses/texts/` | what each native component declares, what the build permits, where each license text comes from |
| Evaluation logic | `buildSrc/src/main/kotlin/com/naviveylin/build/licensing/` | pure Kotlin: expression/election resolution, policy gate, scope classification, asset generation — unit-tested by the build itself |
| Generated output | `licenses/dependencies.json` + `licenses/texts/*` in each APK's assets; `NOTICE` next to each SBOM | what users read, tied to the artifact that was built |

**SBOM license data.** Each component of a variant SBOM carries at least one
license identifier (`license.id`, or a `licenses[].expression` for a
`LicenseRef-`), plus properties: `naviveylin:license:scope`
(`shipped`/`buildTimeOnly`), `naviveylin:license:scope-evidence` (why),
`naviveylin:license:scope-ambiguity` (shipped without symbol evidence),
`naviveylin:license:notice`, and `naviveylin:license:caveat` (an unresolved
doubt, reported rather than hidden).

**Scope is derived from the built artifact** — the variant's stripped native
libraries under `intermediates/stripped_native_libs/<variant>/`, filtered to
the ABIs this build produces. A component is *shipped* when a packaged object
carries its name, or a probe symbol from `probeSymbols` appears in a packaged
object, or one of its static archives reaches a native `target_link_libraries`
call (recorded as ambiguous when no symbol of the component itself was found —
`expat` is the current example). Find-module cache defaults such as
`LIBXML2_LIBRARY` are **not** link inputs; counting them once made protobuf and
libxml2 look shipped. Everything else is `buildTimeOnly`. The curated `scope` in
the map is a cross-check: a disagreement fails the build rather than passing
silently. The SBOM task therefore depends on the variant's native libraries.

**The gate.** `checkLicensePolicy<Variant>` reads the generated SBOM and
`licenses/license-policy.json` and fails when a component's license is missing,
unresolved, not permitted for its scope, or a choice without a recorded
election. `checkLicensePolicy` covers the CI variant; the `release` target gates
both release flavors. It is deliberately **not** wired into `assemble`: a policy
failure must not block unrelated local work, but it must fail the gate that runs
it. Warnings surface every recorded caveat (unresolved evidence or a claim
needing re-confirmation — e.g. libosmscout's version-less LGPL mapping on
submodule bumps) and any license still awaiting the application's own license
decision (`reviewRequired`; currently empty — the GPL-3.0-or-later decision
covers the verified compatible shipped set).

> The gate enforces the policy **declared** in this repository. It is not a
> legal assessment, and passing it does not mean the project's obligations are
> satisfied. The application's own code is licensed under **GPL-3.0-or-later**
> (`LICENSE` declares `SPDX-License-Identifier: GPL-3.0-or-later`; README §License
> repeats it). Because GPL §5 requires a copy of the license with the program,
> the full GPLv3 text is embedded in the inventory (`GPL-3.0-or-later.txt`).
> Older *released* APKs built before this decision carry the previous TBD
> inventory data — immutable, and not re-generated retroactively.

**Policy file** (`licenses/license-policy.json`):

- `permitted.shipped` / `permitted.buildTimeOnly` — two separate lists on
  purpose: `GPL-3.0-only` (the `gettext` build tool) is permitted as build-time
  tooling, and the same license on a *shipped* component fails.
- `elections` — for a component whose license offers a choice, the alternative
  relied upon, and it must be one the declaration actually offers. Currently
  cairo `MPL-1.1`, freetype `FTL`, marisa-trie `BSD-2-Clause`, glib
  `LGPL-2.1-or-later AND LGPL-2.1-only`.
- `licenseRefs` — SPDX's mechanism for licenses outside the SPDX list.
  `LicenseRef-AndroidSDK` (Play Services, terms at a URL, text not distributed)
  is the only remaining entry: first-party code used to resolve through
  `LicenseRef-NaviVeylin`, but since the application license decision it
  resolves to the plain SPDX id `GPL-3.0-or-later` (in `permitted.shipped`, with
  embedded text).
- `textSources` — where each identifier's text comes from, declared rather than
  inferred: `file` (canonical text under `licenses/texts/`), `vcpkgPort` (a
  port's `copyright`), `androidNdk` (the NDK's `NOTICE.toolchain`), or `none`.
  An identifier used by a distributed component without a source fails the
  build. Two examples of why inference was abandoned: the `Apache-2.0` text
  came out as the entire NDK bundle, and `LGPL-2.1-or-later` came out as
  marisa-trie's one-line statement instead of the license text.
- `noticeRequired` — identifiers whose notice must travel with redistribution.
  Only *distributed* components are asked for one. `GPL-3.0-or-later` is listed
  so the first-party license text is embedded like any other distributed
  license.
- `reviewRequired` — identifiers awaiting the project owner's license decision;
  the gate reports them and never treats presence in the file as clearance.
  Currently **empty**: the GPL-3.0-or-later application license decision covers
  the third-party set verified GPLv3-compatible. Entries declare a `components`
  scope (empty = every carrier); the decoder honours it, so a scoped entry warns
  only the named components. The residual evidence duty for libosmscout (no
  version clause → `LGPL-2.1-or-later` conservative mapping) lives in
  `native-license-map.json`'s caveat (submodule LICENSE since 2026-03, commit
  f4a9dabe7: LGPL plus app-store exceptions, **no GPL text**) and is reported by
  the gate as a caveat on every build.

**Generated assets.** `generateLicenseAssets<Variant>` (a `buildSrc` task,
`GenerateLicenseAssets`) writes `licenses/dependencies.json` and
`licenses/texts/*` into `build/generated/assets-licenses/<variant>/`, wired as
that variant's assets source through the Variant API
(`variant.sources.assets.addGeneratedSourceDirectory`), plus `NOTICE` next to the
variant's SBOM. Two constraints learned the hard way: AGP rejects Provider
instances in the SourceSet API, and a single shared generated root leaks one
variant's inventory into another's APK (the automotive merged assets had picked
up `licenses/mobile/debug/`). The app reads `licenses/dependencies.json` from its
own assets — no shared directory, no runtime lookup by flavor.

**A JVM-only test run carries no inventory** (`-PjvmTestsOnly`, change
`fix-jvm-test-run-needs-no-native-tree`, spec `build-sbom`). Because the inventory is a variant asset
source and the unit-test tasks package the variant's assets, the test graph used to carry
`generateLicenseAssets` → `generateSbom` → `mergeNativeSbom`: a tree without a vcpkg checkout could not
configure a single test, and the native section's port list was read while `mergeNativeSbom` was being
*created*. The property leaves the asset source unwired — the chain drops out of the test graph — and the
vcpkg status file is an input only when it is there, with the port list a `Provider` read when the task
runs, so a missing tree fails `mergeNativeSbom` naming the file instead of failing the configuration of
every graph that includes it. `mergeNativeSbom` still refuses to produce an SBOM without that tree, and
"Missing native SBOM data fails generation" is unchanged. The property is **refused** when the same
invocation packages or checks the policy (`assemble*`, `bundle*`, `release`, `build`, `install*`,
`generateSbom*`, `mergeNativeSbom`, `generateLicenseAssets*`, `checkLicensePolicy*`): an artefact built
that way would ship without its `licenses/` assets, which is the guarantee this section states. The
strict path is the CI steps that assemble the APK, generate the SBOM and run the policy gate with the
vcpkg tree present; the assertion is the shell suite `tools/tests/check-jvm-test-graph-selftest.sh`, three
`--dry-run` configurations. That suite needs the Android SDK installed and licensed — every case configures
`:app` — so its CI step sits below `Install Android SDK` and above `Clone vcpkg`, the last point at which the
tree holds no vcpkg checkout; placed above the SDK step it failed five runs with
`LicenceNotAcceptedException`.

**buildSrc.** `./gradlew -p buildSrc test` runs the license suite (52 tests); the
`build` task Gradle runs on every invocation includes them, and unchanged inputs
are up-to-date. Java 17 toolchain is pinned there so Kotlin and Java targets
agree (a newer daemon JVM otherwise emits an inconsistent-target warning).

**CI.** `Check license policy` runs after the SBOM step, and
`Upload license inventory` publishes the generated inventory
(`app/build/generated/assets-licenses/mobileDebug/licenses/**`) so a reviewer can
read it without unpacking an APK.

