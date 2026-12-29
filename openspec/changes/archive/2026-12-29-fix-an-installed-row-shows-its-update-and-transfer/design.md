# Design

LOOP-ROUTE: guidelines/UI.md §10

## Root cause

`MapManagerScreen.kt:103` builds installed `TreeItemData` with `label = entry.name`, and
`MapManagerScreen.kt:268` renders the installed rows with `isDownloading = { false }`,
`downloadState = { null }` and `progress = { 0 }`. `updatesState.updates` and `uiState.updateTransfers`
exist at the call site but are never joined to the installed rows by directory name. The two other
presentation sites inherit the same directory-name/state gap:
`MapManagerDownloadRows.kt:146` passes `directoryName` as the Active Downloads row label, and
`MapUpdatesSection.kt:157` shows `Updating…` without the transfer's percentage.

## Fix

One presentation join at the screen call site:

- Build `updateByDirectory = updatesState.updates.associateBy { it.directoryName }` and a label map that
  prefers `MapUpdateItem.displayName` (falling back to `world_basemap` for a basemap and to the directory
  name otherwise).
- Label each installed tree item from that map, and pass its `MapUpdateItem` and
  `uiState.updateTransfers[entry.name]` into `TreeItemRow`.
- In the installed row, show the localized label, an `Update available · <size>` badge when the update
  state is `UpdateAvailable`, and the running transfer's percentage plus a cancel action that calls
  `viewModel.cancelUpdate(directoryName)`.
- Pass the same label map to `ActiveDownloadsSection` so `UpdateDownloadRow` names the localized map while
  its test tag keeps `update-download-<directoryName>`.
- Add the running transfer's percentage to `UpdateRow`'s `Transferring` branch.
- Add `installed_update_available` to both string locale files; UI.md §10 already owns this rule, so no
  guideline edit is owed.

## Alternatives eliminated

- **Cache an installed-row update state in `MapManagerViewModel`.** The update check is process-scoped and
  the screen already collects `mapUpdates.state`; a view-model copy would duplicate and lag the source of
  truth and would not give the localized name without another copy. Rejected because the join is pure
  presentation over state already collected at the call site.
- **Change only the updates section and Active Downloads.** The reported symptom and the red cases assert
  the installed tree row itself (`installed-row-<directory>`), so a change that leaves
  `TreeItemRow(isDownloading = { false })` untouched cannot make the symptom disappear. Rejected by the
  red test on HEAD.
- **Invent a second update/transfer state model.** `MapUpdatesState` and `uiState.updateTransfers` already
  carry the directory name, display name, download size, progress and cancel action. A new model would
  add state without adding information and could disagree with them. Rejected because the existing data is
  sufficient.

## Blast radius and rollback

Three screen files, one state comment, two string resources and one Compose test class. No persisted data,
no ViewModel or repository behaviour, no native code, no phone/car parity change (the car surface carries no
map-manager screen). Rollback is removing the join, the percent text and the two string keys.

## Verification

- Red on HEAD: `MapManagerInstalledUpdateRowTest` — XML tests="4" failures="4" errors="0"
  timestamp="2026-12-29T10:34:09.807Z".
- Green focused run after the change, plus existing map-manager Compose tests
  (`MapUpdatesSectionTest`, `MapManagerScreenOrderingTest`, `MapManagerInstalledRowSourceComposeTest`,
  `MapManagerStaleNoticeComposeTest`).
- Revert-check: remove the installed-row join once (one mutation), confirm the named installed-row case
  fails at its assertion, restore byte-for-byte, force a green rerun.
- Full gate is run once after the change is archived, by `./tools/loop/gate.sh`.
