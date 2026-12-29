# Tasks — #1791, the installed basemap Update uses the repository's published version

## 1. The cases (`app/src/test/java/com/naviveylin/platform/mapmanager/BasemapSourceSelectionTest.kt`)

- [x] 1.1 Add `repositoryInstalledBasemapUpdateInstallsThePublishedVersion` (`:218`):
      install a basemap whose metadata is older than the manifest, refresh against a repository source,
      assert Update is offered, tap `update()`, and assert a download starts, `/basemap/v27/db.json` is
      requested, and the provider's `/basemap/` archive listing is not read.
      Verification: on HEAD the case fails
      (`AssertionError: the update action starts a download`, `tests="1" failures="1"`,
      `evidence/red-basemap-update.xml`, 2026-12-29T09:57:27.100Z); with the fix the class passes
      (`tests="11" failures="0"`, `evidence/green-basemap-update.xml`, 2026-12-29T09:58:23.479Z).

## 2. The fix (`app/src/main/java/com/naviveylin/platform/mapmanager/BasemapViewModel.kt`)

- [x] 2.1 `update()` (`:375`) branches on `state.sourceIsRepository`: it takes `state.repositoryVersion`
      and calls `downloadRepositoryBasemap(version)` (`:253`) when non-null; otherwise it keeps
      `variants.firstOrNull()` → `download(latest)`.
      Verification: `BasemapSourceSelectionTest#repositoryInstalledBasemapUpdateInstallsThePublishedVersion`
      passes, and the full class (`BasemapSourceSelectionTest`, 11 cases) is green.

## 3. Records

- [x] 3.1 Write the capability delta in `specs/basemap-ui/spec.md` with the scenario naming the case,
      and keep the red/green XMLs under `evidence/`.
      Verification: `bash tools/loop/evidence-check.sh openspec/changes/fix-the-installed-basemap-update-uses-the-repository-version --root .`.
