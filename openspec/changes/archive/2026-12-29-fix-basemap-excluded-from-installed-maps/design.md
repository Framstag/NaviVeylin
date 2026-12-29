# Design

## Context

Evidence and motivation: `proposal.md` — Why. Issue #1790; the basemap lives at
`<mapsRoot>/basemap` (`RepositoryUrlPlanner.BASEMAP_DIRECTORY_NAME`), and the native installed-map scan
reports every directory holding a `types.dat`, including that overlay. `MapTreeDiscovery.under` already
takes an `excludeDirectory` for the basemap; `MapUpdates.installedDatabaseDirectories` excludes it when
reading; the map manager's `installedOnly` path did not, and its regional actions resolved
`mapsRoot/basemap` without going through `BasemapSection`.

## Decisions

### D1 — Exclude the basemap in `MapManagerViewModel`, and refuse basemap targets in its actions

Chosen: one private predicate `isBasemapDirectory(Path)` in `MapManagerViewModel` compares a normalized
absolute path with `<mapsRoot>/basemap` (and paths below it). `refreshInstalledMaps` filters the
`MapTreeDiscovery.installedOnly` result with it before building `pathSet`, `typeShortfalls`, synthetic
entries and the merged `availableEntries`; `downloadMap` and `deleteMap` return early when their target
directory is the basemap, and `downloadRepositoryMap` returns early if the identifier path resolves into
it.

Alternatives the evidence eliminated:

- **Hide the row in `MapManagerScreen` only**: the view model would still publish the basemap in
  `installedMapPaths` and `installedTypeShortfalls`, and the regional download/delete callbacks would
  still act on it; the three acceptance cases fail against such a change.
- **Rely on the repository `idPath.isEmpty()` guard for downloads**: a provider-source entry or a
  non-repository path still reaches `downloadMap`'s native path, and no guard exists for Delete at all;
  the delete case and the provider download case fail.
- **Remove the basemap directory from the native scan globally**: the basemap is a first-class overlay
  that `StartMapResolver` and `BasemapSection` register and reload; changing the shared scan would break
  basemap loading rather than the regional list.

Risk: the predicate compares normalized paths, so a symlinked maps root would need the same normalization
on both sides. `storageManager.mapsRootDir` is the one root every caller resolves against, so both sides
normalize to the same absolute path. Threading: the filter and the action guards run on the view model's
existing `ioDispatcher`/caller path and add no new coroutine or lifecycle owner.

## Open decisions

none

## Verification

- Unit: `MapManagerBasemapExclusionTest` (three named cases, one per delta scenario), red on HEAD
  tests=3 failures=3 (2026-12-29T08:06:06.862Z), green after the fix tests=3 failures=0
  (2026-12-29T08:09:53.196Z).
- Revert-check: removing only the basemap filter makes
  `theBasemapDirectoryIsNotListedAsAnInstalledMap` fail (tests=3 failures=1,
  2026-12-29T08:08:56.211Z); restoring the filter re-runs green.
- Structural: `tools/loop/evidence-check.sh openspec/changes/fix-basemap-excluded-from-installed-maps --root .`,
  `openspec validate fix-basemap-excluded-from-installed-maps --strict` and
  `tools/check-change-readiness.sh openspec/changes/fix-basemap-excluded-from-installed-maps`.
- No on-device step: the behaviour is the view model's state and action targets, asserted on the host;
  the existing emulator evidence for the symptom (basemap row in Installed Maps) is issue #1790's.
