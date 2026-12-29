# Proposal

LOOP-ROUTE: guidelines/Design.md §3

## Why

Repository downloads report progress for every 8 KB chunk, and every chunk starts the foreground
service (`MapDownloadService.update(application, 1)`) and publishes UI state: `publishUpdateProgress`
(`MapManagerViewModelUpdates.kt:148`), the repository map download callback
(`MapManagerViewModel.kt:326`), the repository basemap callback (`BasemapViewModel.kt:267`) and the
provider basemap listener (`BasemapViewModel.kt:320`) all run on every chunk with no throttle, so at
~190 chunks/s across four streams the notification path and recomposition are flooded.

Root cause in one sentence: each progress callback starts a foreground-service update and writes
progress state on every chunk instead of coalescing to a seconds window / percent change.

Evidence — red tests on HEAD:
- `DownloadProgressCoalescingTest` fails 3 of 3 —
  XML `tests="3" failures="3" errors="0" timestamp="2026-12-29T19:08:38.627Z"`
  (`evidence/red-TEST-DownloadProgressCoalescingTest.xml`, also copied to the item's evidence
  directory): the three progress paths emit 50, 50 and 8 service updates instead of one.

**Surface, counted before the plan was fixed:** `LOOK: 9 matches in 4 files —
tools/look.sh 'MapDownloadService\.update|publishUpdateProgress|lastServiceUpdateMs' --path app/src`.

## What Changes

- Add one shared `ProgressPublishThrottle` helper in `platform/mapmanager` that coalesces UI-state
  progress to a percent change or one elapsed second and forwards foreground-service updates at most
  once per second, reading the `EngineTimeSource` seam so tests move time rather than wait.
- Route all four progress callbacks through it: `publishUpdateProgress`, repository map download
  (`publishProgress` / `updateActiveDownloads`, dropping the duplicate direct service update),
  repository basemap download and the provider basemap listener. Both ViewModels expose an internal
  `timeSource` seam replacing the previous `System.currentTimeMillis()` read.
- Add `DownloadProgressCoalescingTest` with three cases (repository update, provider basemap,
  repository basemap) asserting one service update per second and, where controllable, a fresh
  update after the injected clock advances a second.

Affected files:
`app/src/main/java/com/naviveylin/platform/mapmanager/ProgressPublishThrottle.kt`,
`app/src/main/java/com/naviveylin/platform/mapmanager/MapManagerViewModelUpdates.kt`,
`app/src/main/java/com/naviveylin/platform/mapmanager/MapManagerViewModel.kt`,
`app/src/main/java/com/naviveylin/platform/mapmanager/BasemapViewModel.kt`,
`app/src/test/java/com/naviveylin/platform/mapmanager/DownloadProgressCoalescingTest.kt`.

Additive behaviour change: no persisted state, schema, string-resource or native/JNI change.
Rollback: restore the per-chunk service updates and remove the throttle helper and its test.

## Impact

- Capability delta: `map-download-infrastructure` — new requirement "Download progress is
  coalesced".
- Guideline: `guidelines/Design.md` §3 owns the ViewModel state rule; it states no timing rule
  contradicted by coalescing, so no guideline text edit is owed.
