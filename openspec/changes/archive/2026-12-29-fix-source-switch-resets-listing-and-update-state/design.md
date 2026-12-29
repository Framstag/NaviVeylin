# Design

LOOP-ROUTE: guidelines/Design.md §3

## Root cause

`MapManagerViewModel.applySourceSwitch` (`MapManagerViewModel.kt:721`) changed `activeSource` and refreshed
installed maps and repository regions, but did not clear the state fields that came from the previous source.
`refreshRepositoryRegions` (`MapManagerViewModel.kt:775`) merges the new leaves with the old
`availableEntries`, so provider catalog entries stayed beside the new repository leaves. In parallel,
`MapUpdates` (`MapUpdates.kt:232`) kept its last report list filtered only by installation and its
`lastAttemptFailure`, and no code path reset that state or started a check for the new source.

## Fix

One switch path, two state resets:

- In `MapManagerViewModel.applySourceSwitch`, after the new selection is persisted, clear
  `availableEntries`, `repositoryLeaves`, `repositoryRegionLabels` and `leafMetadata` in the same
  `_uiState.update` that sets `activeSource = target`. The following `refreshInstalledMaps()` and
  `refreshRepositoryRegions()` rebuild the listing for the target source only.
- Call `mapUpdates.onSourceSwitched()` (`MapUpdates.kt:139`). It runs on the update check's dispatcher,
  takes `checkMutex.withLock` so a check still running for the old source cannot write a stale result after
  the reset, sets the published state to `MapUpdatesState()`, clears `mapUpdateCheckAt` and `mapUpdates` in
  the settings file, then runs `runCheckLocked()` against the now-persisted active source. The built-in
  provider's `runCheckLocked` returns early after the reset, so no report or failure remains for it either.
- `runCheck` keeps its non-blocking `tryLock` for the daily and manual entry points and delegates the body to
  `runCheckLocked` (`MapUpdates.kt:163`), preserving the `isChecking = false` cleanup in `finally`.

## Alternatives eliminated

- **Only call `checkNow()` from the switch**: `checkNow()` publishes the stored report first and leaves
  `lastAttemptFailure` until a repository check starts; switching to the built-in provider returns before
  clearing anything. The persisted report would also still name the previous source across a restart.
- **Only clear the view model state and let the screen's effect reload**: the screen reloads repository
  leaves, but nothing reset `MapUpdates` or persisted a cleared report, so the old failure and timestamp
  stayed on screen and no check ran against the new source.
- **Clear settings without waiting for a running check**: an in-flight check of the old source could finish
  after the reset and persist its report again; holding the existing mutex orders the new check after it.

## Blast radius and rollback

The change touches only `MapManagerViewModel.applySourceSwitch` and `MapUpdates`; the daily/manual check
entry points and their throttle behaviour are unchanged. Rollback is reverting the two production files and
removing the new test class.
