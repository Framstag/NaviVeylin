# Tasks

## 1. Exclude the basemap from the regional map manager (spec `map-updates` — "The basemap overlay is not listed as an installed map")

- [x] 1.1 In `app/src/main/java/com/naviveylin/platform/mapmanager/MapManagerViewModel.kt`, add
  `isBasemapDirectory(Path)` and filter the basemap directory out of
  `MapTreeDiscovery.installedOnly(downloadManager.installedMaps)` before `pathSet`, `typeShortfalls`,
  synthetic entries and merged `availableEntries` (`MapManagerViewModel.kt:214`, `:256`); refuse
  download and delete targets in the basemap directory (`MapManagerViewModel.kt:319`, `:385`, `:509`).
  Verify: `MapManagerBasemapExclusionTest` green, tests=3 failures=0 (2026-12-29T08:09:53.196Z,
  `evidence/TEST-MapManagerBasemapExclusionTest.xml`).
- [x] 1.2 Add `app/src/test/java/com/naviveylin/platform/mapmanager/MapManagerBasemapExclusionTest.kt`
  with the three delta scenarios and record native download requests in
  `FakeMapDownloadManager.downloadRequests`. Verify: red on HEAD before the production change,
  tests=3 failures=3 (2026-12-29T08:06:06.862Z,
  `evidence/TEST-MapManagerBasemapExclusionTest-red.xml`), green after it (task 1.1).
- [x] 1.3 Revert-check (one mutation): remove the basemap filter in `refreshInstalledMaps` and confirm
  `MapManagerBasemapExclusionTest#theBasemapDirectoryIsNotListedAsAnInstalledMap` fails; restore the
  filter and re-run forced with `-PforceTests --no-build-cache`. **Recorded**: mutation tests=3 failures=1
  (2026-12-29T08:08:56.211Z, `evidence/TEST-MapManagerBasemapExclusionTest-mutation.xml`); restored tree
  tests=3 failures=0 (2026-12-29T08:09:53.196Z, `evidence/TEST-MapManagerBasemapExclusionTest.xml`).
- [x] 1.4 Bookkeeping: copy the three XMLs into `evidence/`, run
  `bash tools/loop/evidence-check.sh openspec/changes/fix-basemap-excluded-from-installed-maps --root .`,
  `openspec validate fix-basemap-excluded-from-installed-maps --strict` and
  `tools/check-change-readiness.sh openspec/changes/fix-basemap-excluded-from-installed-maps`, then
  archive the change with `openspec archive --yes`. Verify: evidence-check reports no FAIL, both
  validators pass, and the archived change holds the merged `map-updates` delta.
