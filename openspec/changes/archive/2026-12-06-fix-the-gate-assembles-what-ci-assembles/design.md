# Design: the gate packages what the pipeline packages

## Root cause

The gate's map has one compiled row and it is a test invocation (`tools/loop/loop.conf:1068`), so the pipeline's
build step (`:app:assembleMobileDebug`, `.github/workflows/build.yml:330`) has no row of its own and no delta ever
owes it: compilation outside a unit-test source set is unmeasured by the run and measured by `main`.

## The single fix

A second compiled row, owed by the same paths and run alone:

- `tools/loop/gate.sh` reads `LOOP_GATE_PACKAGE_CMD` beside `LOOP_GATE_COMPILED_CMD` and appends it to the owed list
  as a `compiled` step when a delta's path set matches `LOOP_GATE_COMPILED_PATTERNS` — after the compiled step, so
  the suites that read the build directory still start after the build it owns. The kind already means "runs alone"
  to the wave loop, so nothing else moves.
- The base-red pre-flight owes it too, so the record it writes is keyed by the same command the gate will name.
- `tools/loop/loop.conf` carries the value: `./gradlew :app:assembleMobileDebug --no-build-cache`.
- `gate#theCompiledStepPackagesWhatThePipelinePackages` reads the pipeline's build step and refuses a profile whose
  packaging row does not name the Gradle packaging task it runs, and refuses a packaging row that carries
  `-PjvmTestsOnly`.

## Alternatives the evidence eliminated

- **One invocation carrying both** (`./gradlew test … :app:assembleMobileDebug`): refused by the tree itself.
  `app/build.gradle.kts:183` fails such an invocation and says "Run the test suite and the packaging as two
  invocations, or drop -PjvmTestsOnly".
- **Dropping `-PjvmTestsOnly` from the compiled step**: the unit-test graph then carries
  `generateLicenseAssets` → `generateSbom` → `mergeNativeSbom`, the configuration a tree without a vcpkg checkout
  cannot make (issue #270, spec `build-sbom` — "A JVM-only test run does not require the native tree"). The loop's
  gate would then depend on the native checkout for every compiled delta, which is a cost the test suite does not
  need to pay.
- **A compiled row written as a `;`-separated list of commands**: the profile's value would then be a program, and
  the gate's own tally, the run's spend classification and every existing case that writes a one-command
  `LOOP_GATE_COMPILED_CMD` fixture would have to learn a second shape to say what one extra row says plainly.

## Blast radius

`tools/loop/gate.sh` (one read, one owe branch), `tools/loop/loop.conf` (one value and the comment above it),
`tools/loop/tests/cases/gate.sh` (one case), `tools/loop/tests/loop-case-index.sh` (its two index lines),
`guidelines/Build.md` §3 (the paragraph that records the map's residuals). No compiled file: the engine is shell,
and the gate this change owes is the loop selftest suite.

## Rollback

Empty `LOOP_GATE_PACKAGE_CMD` in the profile and both owe branches close: the gate is byte-identical in behaviour
to the base for every delta. The engine change is additive; nothing reads the key when it is empty.

## Cost and risk

The packaging invocation measured in this worktree: `BUILD SUCCESSFUL in 1m 57s`, 121 tasks, 54 executed, with
`VCPKG_ROOT` unset (`evidence/assemble-probe.log`); with `VCPKG_ROOT` set as the gate's environment sets it, the
same invocation is `BUILD SUCCESSFUL` and its SBOM tasks (`downloadSbomCli`, `generateSbomJvmMobileDebug`,
`mergeNativeSbom`, `generateSbomMobileDebug`, `generateLicenseAssetsMobileDebug`) are `UP-TO-DATE` in this tree —
their first run is a download the pipeline already makes, and a gate that cannot reach it fails red rather than
green, which is the direction this change wants.
