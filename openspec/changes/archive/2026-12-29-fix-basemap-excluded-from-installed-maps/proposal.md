# Proposal

## Why

The map manager's installed-map list reports the basemap directory as a regional installation, judges
it against the regional stylesheet, and offers regional Download and Delete actions that do not work or
target the wrong path (issue #1790).

Root cause: `MapManagerViewModel.refreshInstalledMaps` hands the native installed list to
`MapTreeDiscovery.installedOnly` without excluding the basemap directory
(`app/src/main/java/com/naviveylin/platform/mapmanager/MapManagerViewModel.kt:214`), so the synthetic
installed row, its `installedTypeShortfalls` entry and the merged `availableEntries` all include the
basemap; `downloadMap` and `deleteMap` then act on that name through the regional paths
(`MapManagerViewModel.kt:383`, `MapManagerViewModel.kt:507`). The basemap is an overlay owned by
`BasemapSection`, not a regional installation.

Red test on HEAD: `MapManagerBasemapExclusionTest` exercises the three user-visible halves and fails
all three cases — tests=3 failures=3 (2026-12-29T08:06:06.862Z,
`evidence/TEST-MapManagerBasemapExclusionTest-red.xml`):
`theBasemapDirectoryIsNotListedAsAnInstalledMap` (basemap listed in `installedMapPaths` and in
`installedTypeShortfalls`), `theRegionalDeleteActionDoesNotDeleteTheBasemap` (native delete called for
the basemap) and `theRegionalDownloadActionDoesNotDownloadTheBasemap` (native download called for it).

Owning requirement: `map-updates` gains "The basemap overlay is not listed as an installed map".

LOOP-ROUTE: guidelines/DesignStack.md §9

## What Changes

- Exclude the basemap directory from the map manager's regional installed-map scan, its stylesheet
  shortfall map, its synthetic entries and its merged available entries.
- Refuse regional Download and Delete calls whose target directory is the basemap directory, so the
  basemap remains managed only by `BasemapSection`.

## Capabilities

### New Capabilities

_None._

### Modified Capabilities

- `map-updates`: adds one requirement — **the basemap overlay is not listed as an installed map**.
  Existing requirements for installed maps, staleness reporting and repository updates are unchanged.

## Impact

**Scope: phone only.** The map manager screen exists only on the phone variant; the basemap itself and
the shared map-tree discovery are untouched.

Affected files:

- `app/src/main/java/com/naviveylin/platform/mapmanager/MapManagerViewModel.kt` — the basemap exclusion
  during `refreshInstalledMaps`, the shared `isBasemapDirectory` predicate, and the download/delete
  guards.
- `app/src/test/java/com/naviveylin/platform/mapmanager/MapManagerBasemapExclusionTest.kt` — the three
  acceptance cases.
- `app/src/test/java/com/framstag/libosmscout/client/FakeMapDownloadManager.kt` — records native download
  requests so the download case can assert the regional path is never entered.

**Additive and reversible**: no stored state or storage layout changes; rollback reverts this change.
No guideline edit is owed: the maps/data rule in `guidelines/DesignStack.md` already requires every
lister to read the tree through `MapTreeDiscovery`; this change makes the map manager's reader honour
that for the basemap without introducing a new rule.

surface: 3 scenarios in 1 delta file, 1 view-model predicate and 6 guarded sites, 1 new test class,
1 fake-download seam — `grep -c '#### Scenario:' openspec/changes/fix-basemap-excluded-from-installed-maps/specs/map-updates/spec.md`
