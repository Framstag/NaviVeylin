# Proposal

LOOP-ROUTE: guidelines/UI.md §10

## Why

The map manager already knows that an installed map has an update and that its transfer is running, but the
installed tree row reflects neither state. `app/src/main/java/com/naviveylin/platform/mapmanager/MapManagerScreen.kt:103`
labels every installed entry by its directory name, and `MapManagerScreen.kt:268` renders its `TreeItemRow`
with `isDownloading = { false }`, `downloadState = { null }` and `progress = { 0 }`; neither
`updatesState.updates` nor `uiState.updateTransfers` is joined to the installed rows by directory name. The
transfer is therefore visible only in Active Downloads, whose row labels it by the directory name
(`app/src/main/java/com/naviveylin/platform/mapmanager/MapManagerDownloadRows.kt:146`), while the updates
row shows only `Updating…` with no percentage
(`app/src/main/java/com/naviveylin/platform/mapmanager/MapUpdatesSection.kt:157`).

Root cause in one sentence: the screen builds installed rows and transfer rows from directory names and
static defaults instead of joining the existing update list and transfer map by directory name.

Evidence — red test on HEAD: `MapManagerInstalledUpdateRowTest` fails 4 of 4 cases —
XML `tests="4" failures="4" errors="0" timestamp="2026-12-29T10:34:09.807Z"`
(`evidence/red-TEST-MapManagerInstalledUpdateRowTest.xml`, also copied to the item's evidence directory):
`installedRowShowsLocalizedNameAndUpdateBadge`, `installedRowShowsLiveProgressAndCancels`,
`activeDownloadNamesTheLocalizedMapName`, `updatesSectionShowsTransferPercent`.

**Surface, counted before the plan was fixed:** `LOOK: 35 matches in 12 files — tools/look.sh 'installed-row|UpdateDownloadRow|updateTransfers'`.

## What Changes

- Join each installed tree row with `MapUpdatesState.updates` and `MapManagerUiState.updateTransfers` by
  directory name: show the localized display name when known, an update badge carrying the download size,
  and the live transfer percent with a cancel action.
- Label the Active Downloads update row with the localized map name while keeping the directory name in the
  test tag that identifies the installation.
- Show the transfer percentage in the updates-section row beside the existing `Updating…` state.
- Add the new user-facing string to `values/strings.xml` and `values-de/strings.xml` (UI.md §10).

Affected files:
`app/src/main/java/com/naviveylin/platform/mapmanager/MapManagerScreen.kt`,
`app/src/main/java/com/naviveylin/platform/mapmanager/MapManagerDownloadRows.kt`,
`app/src/main/java/com/naviveylin/platform/mapmanager/MapUpdatesSection.kt`,
`app/src/main/java/com/naviveylin/feature/mapmanager/MapManagerState.kt` (comment),
`app/src/main/res/values/strings.xml`, `app/src/main/res/values-de/strings.xml`, and
`app/src/test/java/com/naviveylin/platform/mapmanager/MapManagerInstalledUpdateRowTest.kt`.

This is an additive presentation change with no persisted state or schema changes and no native/JNI change.
Rollback: revert the row join and the new string resources; the persisted update state already existed.

## Impact

- Capability delta: `map-updates` — new requirement "An installed map row reflects its available update and
  transfer".
- Guideline: `guidelines/UI.md` §10 (Internationalisation / Localisation) already owns the resource rule;
  this change adds the key to both locales and owes no guideline text edit.
