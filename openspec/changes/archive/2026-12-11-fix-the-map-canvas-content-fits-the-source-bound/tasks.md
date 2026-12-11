# Tasks — the map canvas content file fits the source bound

## 1. The red case first

- [x] 1.1 Write `app/src/test/java/com/naviveylin/platform/map/MapCanvasContentSizeTest.kt`: two cases, the bound read
  from `tools/sensors/sensors.json` (its one owner), the paths relative to the `app` module directory as
  `MapMenuBackOrderComposeTest` reads them.
  Verify: `./gradlew :app:testMobileDebugUnitTest --tests "com.naviveylin.platform.map.MapCanvasContentSizeTest" -PforceTests --no-build-cache` → red on HEAD, `tests="2" failures="2" errors="0"`.
- [x] 1.2 Copy that XML to `evidence/red.xml` the moment it is produced.
  Verify: the file exists and its `tests=`/`failures=` pair is the one quoted in `proposal.md`.

## 2. The split

- [x] 2.1 Create `app/src/main/java/com/naviveylin/platform/map/MapCanvasDisplayActions.kt` holding `MapDisplayStates`
  and `MapDisplayActions` as `internal class`, byte-identical to what they replace, with the imports `design.md` names.
  Verify: `git diff` shows no line of either class changed other than `private class` → `internal class`.
- [x] 2.2 Remove lines 928–1100 from `MapCanvasScreenContent.kt` and nothing else.
  Verify: `./tools/look.sh 'MapDisplayActions'  --path app/src/main` names the new file and the two call sites at
  `MapCanvasScreenContent.kt:403`/`:416` only.
- [x] 2.3 Run the two cases again, green, and copy the XML to `evidence/green.xml`.
  Verify: `tests="2" failures="0" errors="0"`.
- [x] 2.4 Run the file-reading case the split could disturb, `MapMenuBackOrderComposeTest`, green.
  Verify: `./gradlew :app:testMobileDebugUnitTest --tests "com.naviveylin.platform.map.MapMenuBackOrderComposeTest" -PforceTests --no-build-cache` → `failures="0"`. (This change touches a Kotlin source, so this is a test-only scoping of one case, not the gate.)

## 3. The figures a passing structure run pins

- [x] 3.1 `StructureReportTest#greenRunPrintsFigures` pins the tree's own `files=` and `extent=` figures, so the two
  source files this change adds move them 920 → 922 and 43 → 44 (the `com.naviveylin.platform.map` row's extent, which
  `architecture/baseline.tsv:92` already grants past the ceiling).
  Verify: `./gradlew :architecture:test -PforceTests --no-build-cache` → green, its summary line reading
  `rows=57 files=922 exemptions=19 rules=12 extent=44`.

## 4. The row's own figure, before and after

- [x] 4.1 Re-take the row: `bash tools/sensors/run.sh --only source-size`.
  Verify: the output carries `source-size: lines=927 path=app/src/main/java/com/naviveylin/platform/map/MapCanvasScreenContent.kt`
  and no condition line for this path; copy the run to `evidence/source-size-after.log`.

## 5. Evidence, classification and archive

- [x] 5.1 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-map-canvas-content-fits-the-source-bound --root .`
  → PASS.
- [x] 5.2 Classify the delta's one capability id in `tools/feature-list/specs.json` (area, `userVisible`, `surfaces`)
  if `map-canvas-screen` is not already named there.
- [x] 5.3 `openspec archive --yes` after the gate.

## 6. The gate

- [ ] 6.1 `./tools/loop/gate.sh` once, detached, its log polled until the `LOOP-GATE:` line — a compiled delta owes the
  build's gate, and this change touches production Kotlin.
  Verify: `LOOP-GATE: tests=<n> failures=0 errors=0`.
