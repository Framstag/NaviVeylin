# Design

LOOP-ROUTE: guidelines/Design.md §3

## Root cause

Every progress callback in `BasemapViewModel` and `MapManagerViewModel`/`MapManagerViewModelUpdates`
runs on each 8 KB database chunk and immediately calls `MapDownloadService.update(application, 1)`
and publishes UI state; only `MapManagerViewModel.updateActiveDownloads()` had a 1-second service
throttle, and its read was `System.currentTimeMillis()`, while the basemap and repository-update
paths had none.

## Fix

- Extract `ProgressPublishThrottle` (single source of truth, `guidelines/Design.md` — single source of
  truth) holding two decisions, both read from `EngineTimeSource`: `shouldUpdateService()` returns true at most once per
  1000 ms; `shouldPublishState(key, percent)` returns true on a percent change or after 1000 ms.
- Give `BasemapViewModel` and `MapManagerViewModel` an internal `timeSource: EngineTimeSource`
  property (default `EngineTimeSource.System`) and a throttle built over it, so tests advance a
  controlled clock instead of sleeping (spec `unit-test-suite-runtime` — "A unit test controls the
  time its subject waits on").
- `publishUpdateProgress` publishes the transfer row only when `shouldPublishState` allows and
  updates the service only when `shouldUpdateService` allows.
- Repository map download drops its duplicate direct `MapDownloadService.update`; `publishProgress`
  coalesces its UI-state write and `updateActiveDownloads` throttles the service via the shared helper.
- Both `BasemapViewModel` callbacks (`createDownloadListener` and `downloadRepositoryBasemap`)
  coalesce UI-state progress and throttle the service through the helper.
- Tests inject a mutable `EngineTimeSource`, assert one update for 50 (or 8) same-second chunks and
  assert a fresh update after advancing the clock by 1000 ms on the two paths whose clock can be
  advanced mid-case.

## Blast radius

Only the two ViewModels in `platform/mapmanager`, the new helper file and one new test class. The
provider and repository download flows keep their state shapes, completion/error paths and service
start/stop lifecycle; only the frequency of progress writes and service updates changes. No persisted
state, string resources, native/JNI or database format is touched.

## Alternatives eliminated

- **Throttle only the repository paths** — leaves the provider basemap listener unthrottled (red case
  2) and duplicates the rule in three files; the shared helper covers all four paths.
- **Coalesce on percent only** — unchanged percents (e.g. the first 0 % of a large file) would emit
  for every chunk; the 1-second window bounds writes even when the percent does not move.
- **Keep `System.currentTimeMillis()` at the throttle** — the unit-test spec requires an injected time
  source for a case whose subject decides from a time window; tests would depend on wall time.
