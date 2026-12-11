# Tasks — fix-the-car-renderer-under-the-size-bound

No requirement changes, so no task changes a spec; each task names the shipped requirement that holds the
claim it verifies: `backlog-sensors` — "A source file's size is a declared check"
(`openspec/specs/backlog-sensors/spec.md:508`), the row whose fingerprint the item closes under.

## 1. Before the move — the numbers the delta must move

- [x] 1.1 Take the red number with the row's own measurement, not a second copy of it:
  `SENSORS_THRESHOLD=1000 SENSORS_CONDITIONS='[]' bash tools/sensors/metrics/source-size.sh` →
  `"measurement":"1107","verdict":"violation"` under fingerprint `d85c2f0d…` on base `2961fee39d8c041646428381d819777c105b5d44`
  (`evidence/red-probe-head.log`). Parent: `backlog-sensors` — the row files one item per path, over the
  bound, and closes it when the path drops under.
- [x] 1.2 Count the surface the move touches before fixing the plan:
  `tools/look.sh '\.(reCenter|reengageFollow|isFollowMode|onSurfaceCreated|onSurfaceDestroyed|publishFrameWaitExhausted)\(' --path auto/src --files`
  → 27 files, 177 call sites, and no case names the file a member lives in. Parent: the same requirement —
  a per-file row is moved by a per-file change, not by a rename.
- [x] 1.3 Find the members the car renderer's cases intercept, by measurement rather than by reading: the
  attempts that moved `setGpsMarker`..`destinationMarkerState`, `markerViewport`, `committedViewportCenter`,
  `activeBackgroundJobCount` and (separately) the pane/inset setters left six cases red, listed in
  `design.md`'s "Why these members". Verified by 3.2's suite.

## 2. The move

- [x] 2.1 `reCenter`, `reengageFollow`, `isFollowMode` → `AutoMapRendererFollow.kt` as
  `AutoMapRenderer.` extensions, 82 lines out of the class. Verified by 3.2 (`AutoMapRendererFollowAnchorTest`
  drives all three and `FreeDrivingScreenTest` re-engages follow through its import).
- [x] 2.2 The bodies of `onSurfaceCreated` / `onSurfaceDestroyed` → `AutoMapRendererRender.kt` as
  `applySurfaceCreated` / `applySurfaceDestroyed`, the members reduced to one-line delegations so the case
  that verifies their ordered record keeps it. Verified by 3.2 (`RendererGateTest`,
  `AutoMapRendererSurfaceOwnershipTest`).
- [x] 2.3 `publishFrameWaitExhausted` → `AutoMapRendererLoops.kt` as an extension, 12 lines out of the class.
  Verified by 3.2 (`AutoMapRendererFrameWaitTest`, `AutoMapRendererLoopConfinementTest`).
- [x] 2.4 No new file: the members land in the topic file that already exists, so
  `architecture/structure.tsv` gains no row and its file count stays at 920. Verified by 3.2
  (`StructureReportTest`).

## 3. Verification

- [x] 3.1 `./gradlew :auto:compileDebugKotlin` — the moved bodies compile against the class they extend.
- [x] 3.2 `./gradlew :auto:testDebugUnitTest :architecture:test` — 1 020 + 48 cases, green; the focused XMLs
  are in `evidence/` (`RendererGateTest` `tests="22" skipped="0" failures="0"`,
  `AutoMapRendererFollowAnchorTest` `tests="11" skipped="0" failures="0"`).
- [x] 3.3 `SENSORS_THRESHOLD=1000 SENSORS_CONDITIONS='[{"state":"OPEN","condition":{"path":"auto/src/main/java/com/naviveylin/auto/render/AutoMapRenderer.kt"}}]' bash tools/sensors/metrics/source-size.sh`
  → `"measurement":"983","verdict":"clear"` (`evidence/green-probe.log`). Parent: `backlog-sensors` — the
  row's clearing pass is what closes the item.
- [x] 3.4 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-car-renderer-under-the-size-bound --root .`
  — this change's own pointers.
