# Design — release-script

## Context

`app/build.gradle.kts` bumps the version only when the Gradle invocation contains the literal task `release`:
`isReleaseBuild = gradle.startParameter.taskNames.any { it == "release" }`. `nextReleaseVersion()` reads
`app/release-version.properties` (`lastDate`, `runningNumber`, `versionCode`) and writes the next
`<yyyy>-<MM>-<dd>-<N>` with `versionCode + 1`; without the task name every other build uses
`FALLBACK_VERSION_NAME` / `FALLBACK_VERSION_CODE = 19`.

`tools/gen-feature-list.sh` takes `--release <versionName>` as an input (it never discovers the version),
writes `FEATURES.md`, `RELEASE-NOTES.md`, `STORE-LISTING.md`, a snapshot under
`tools/feature-list/snapshots/` and the area cache; its prose seam is filled by one subagent per bundle.

Gradle Play Publisher uploads `app/src/main/play/release-notes/<lang>/default.txt` with the bundle, so the
files must be written after the feature-list run and before the Gradle invocation.

## Decisions

### D1 — The script computes the version, the Gradle build still bumps it

Alternatives: (a) run Gradle `release` first and read the version back, (b) compute the next version in the
script from the same state file and Gradle confirms it.

Chosen (b): the feature documents need the version before the Gradle run, and reading the state file with
the same arithmetic as `nextReleaseVersion()` is deterministic and checkable. The script passes the computed
version to `gen-feature-list.sh` and asserts the Gradle output's `NaviVeylin release: <version>` line equals
it.

### D2 — Stop at the prose seam rather than phrase in the script

The script emits the bundles and exits when any area needs prose; it does not call a model itself. The caller
(a person or the loop) fills the sections and re-runs with `--sections <dir>`. This keeps the model out of the
release path and makes a stale-prose release impossible.

### D3 — Release notes come from STORE-LISTING.md

The English release note is the `STORE-LISTING.md` section with the `**keyword**` wrappers and `<!-- cap -->`
comments stripped; the German file is translated by the caller when the script stops at the notes step, or read
from a prepared file. Both are checked against the 500-character limit by `tools/check-store-metadata.sh`
before Gradle runs.

## Open decisions

none
