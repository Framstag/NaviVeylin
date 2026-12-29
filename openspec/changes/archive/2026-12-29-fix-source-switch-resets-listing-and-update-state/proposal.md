# Proposal

LOOP-ROUTE: guidelines/Design.md §3

## Why

After switching from the built-in Karry provider to a repository source, the map manager screen could still
carry the previous source's available entries, the previous update report and failed attempt, and no fresh
update check ran. `MapManagerViewModel.applySourceSwitch`
(`app/src/main/java/com/naviveylin/platform/mapmanager/MapManagerViewModel.kt:721`) updated `activeSource`
and refreshed maps, but left `availableEntries`, `repositoryLeaves`, `repositoryRegionLabels` and
`leafMetadata` as they were; `refreshRepositoryRegions`
(`MapManagerViewModel.kt:775`) then merged its leaves with those existing entries, so provider catalog rows
survived the switch. `MapUpdates` (`app/src/main/java/com/naviveylin/mapsource/MapUpdates.kt:232`) published
the persisted report and kept `lastAttemptFailure` from its own state, and nothing reset that state or ran a
check on the switch.

Root cause in one sentence: a confirmed source switch neither cleared the screen state derived from the
previous source nor reset and re-ran the update state that belonged to it.

Evidence — red test on HEAD: `MapManagerSourceSwitchResetTest` fails 2 of 2 cases — XML
`tests="2" failures="2" errors="0" timestamp="2026-12-29T11:44:00.337Z"`
(`evidence/red-TEST-MapManagerSourceSwitchResetTest.xml`, also copied to the item's evidence directory):
`switchToRepositoryClearsProviderListing`, `switchToRepositoryResetsUpdateStateAndChecksNewSource`.

**Surface, counted before the plan was fixed:** `LOOK: 29 matches in 17 files — tools/look.sh 'applySourceSwitch|refreshRepositoryRegions|onSourceSwitched'`
(29 sites against the 30 allowed by the worker's 300-turn bound).

## What Changes

- Clear the source-derived screen state on a confirmed switch in `MapManagerViewModel.applySourceSwitch`
  (`MapManagerViewModel.kt:738`): `availableEntries`, `repositoryLeaves`, `repositoryRegionLabels` and
  `leafMetadata` are emptied before the refresh for the new source runs.
- Add `MapUpdates.onSourceSwitched()` (`MapUpdates.kt:139`), called by the view model once the switch has
  persisted the new selection: it waits for any running check, clears the in-memory state and the persisted
  `mapUpdateCheckAt`/`mapUpdates`, then runs one check against the new source. `runCheck` is split so the
  check body runs under the lock it already owns (`MapUpdates.kt:163`).
- Add `MapManagerSourceSwitchResetTest` covering the provider-to-repository listing switch and the
  repository-to-repository update-state reset with a fresh check against the new source.

Affected files:
`app/src/main/java/com/naviveylin/platform/mapmanager/MapManagerViewModel.kt`,
`app/src/main/java/com/naviveylin/mapsource/MapUpdates.kt`, and
`app/src/test/java/com/naviveylin/platform/mapmanager/MapManagerSourceSwitchResetTest.kt`.

This is a bug-fix change with no schema, persistence-shape or native/JNI change. Rollback: revert the two
production files and remove the new test class; the persisted update state fields already existed.

## Impact

- Capability delta: `map-source-selection` — new requirement "A source switch replaces the previous source's
  listing and update state".
- Guideline: `guidelines/Design.md` §3 owns ViewModel and state; this change makes the screen state follow
  the active source as that section requires and owes no guideline text edit.
