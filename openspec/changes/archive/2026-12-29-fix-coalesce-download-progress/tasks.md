# Tasks — coalesce download progress updates

LOOP-ROUTE: guidelines/Design.md §3

## 1. Red cases on HEAD

- [x] 1.1 Run `./gradlew :app:testMobileDebugUnitTest --tests
  "com.naviveylin.platform.mapmanager.DownloadProgressCoalescingTest" --no-build-cache` with the
  production code still on HEAD. Verify: XML `tests="3" failures="3" errors="0"` (timestamp
  `2026-12-29T19:08:38.627Z`), retained as
  `evidence/red-TEST-DownloadProgressCoalescingTest.xml` and copied to the item evidence directory.

## 2. Shared throttle and all four progress paths

- [x] 2.1 Add `ProgressPublishThrottle` in `platform/mapmanager` reading `EngineTimeSource`, with
  per-second service updates and percent-or-second UI-state publishing.
- [x] 2.2 Route `MapManagerViewModelUpdates.publishUpdateProgress`, `MapManagerViewModel`'s
  progress/service path (dropping the duplicate direct service update) and both `BasemapViewModel`
  progress callbacks (provider listener and repository basemap) through the helper; add the internal
  `timeSource` seam to both ViewModels.
- [x] 2.3 Run `./gradlew :app:testMobileDebugUnitTest --tests
  "com.naviveylin.platform.mapmanager.DownloadProgressCoalescingTest" --no-build-cache`. Verify: XML
  `tests="3" failures="0" errors="0"` (timestamp `2026-12-29T19:09:52.934Z`), retained as
  `evidence/green-TEST-DownloadProgressCoalescingTest.xml` and copied to the item evidence directory.
- [x] 2.4 Run the affected suites `MapManagerUpdatesQueueTest`, `BasemapViewModelTest`,
  `BasemapSourceSelectionTest`, `MapDownloadServiceRepositoryLifecycleTest` and
  `MapManagerInstalledUpdateRowTest` via `:app:testMobileDebugUnitTest --no-build-cache`: BUILD
  SUCCESSFUL.

## 3. Evidence and archive before the gate

- [x] 3.1 Copy the red and green XMLs into `evidence/`, run
  `bash tools/loop/evidence-check.sh openspec/changes/fix-coalesce-download-progress --root .`, and
  confirm the delta classification in `tools/feature-list/specs.json` already names
  `map-download-infrastructure`.
- [x] 3.2 Archive the change with `openspec archive --yes` before running the gate.
