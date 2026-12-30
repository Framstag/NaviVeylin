# Proposal

LOOP-ROUTE: guidelines/Design.md §4

## Why

Issue **#1839**. Repository metadata probes had no shared concurrency bound. `MapUpdateChecker.check()`
(`core/src/main/java/com/naviveylin/core/mapsource/MapUpdateCheck.kt:80-92`) compared installed regional
maps with a sequential `forEach`, while `MapManagerViewModel.probeLeavesUnder()`
(`app/src/main/java/com/naviveylin/platform/mapmanager/MapManagerViewModel.kt:875-882`) started one
`viewModelScope.launch` per leaf through `probeLeaf()` (`:832-851`) with no cap.

Root cause in one sentence: repository metadata fetches are issued through separate serial/unbounded
call paths, so no single limiter bounds the number of fetches in flight.

The owner's decision on **#1798** settles the bound at **4**; this change does not reopen that decision.

Red test: `MapUpdateCheckerTest.concurrentInstalledRegionComparesStayWithinTheBound` fails on HEAD because
the installed-region probes are serial and never reach the required four-probe concurrency. The same
fake-fetch measurement is added for the view-model leaf path in
`MapManagerRepositoryTreeTest.concurrentLeafProbesStayWithinTheBound`.

Surface, counted before the plan was fixed: `LOOK: 26 matches in 9 files — tools/look.sh 'compareRegion|probeLeavesUnder|probeLeaf|metadataOf'`.
The affected production paths are `MapUpdateChecker.kt`, `RepositorySource.kt`, `MapSourceRegistry.kt`,
`MapUpdates.kt`, and `MapManagerViewModel.kt`; affected cases are the two red cases above and existing
repository/update suites.

## What Changes

- Add one process-wide metadata-probe limiter with four permits, shared by the update-check path and the
  repository-tree leaf-probe path.
- Let installed regional comparisons run concurrently while each metadata fetch holds a permit, preserving
  result ordering and leaving basemap comparison covered by the same bound.
- Apply the limiter to repository metadata reads used by leaf probes, so expanding a directory starts no
  more than four metadata fetches at once.
- Add host tests that count concurrent fake fetches and assert the peak is four.

This is additive and internal. Rollback: remove the limiter and restore sequential comparisons/leaf probes;
no stored data or public API changes.

Affected modules: `:core` (repository protocol and update checker), `:app` (source registry, update service,
map-manager ViewModel). Guideline affected: `guidelines/Design.md` §4 (threading and bounded background work).
