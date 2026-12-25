# Tasks — the map-source domain leaves com.naviveylin.data

Item #1656. Parent capabilities: `package-structure` (*A row's extent is bounded*, *An undeclared package
fails by default*) and `architecture-test-suite` (*The baseline is shrink-only*, *A green run reports what it
verified*).

LOOP-ROUTE: guidelines/Structure.md §5

## 1. Declare the new row and move the nine files

- [x] 1.1 Add `app  com.naviveylin.mapsource  platform  -  concept,port` to `architecture/structure.tsv`
  beside the remaining `com.naviveylin.data` row, and record the migration in the comment block. Verify:
  the declaration reads 59 rows and the structure check passes.
  — Done. Row added; `StructureReportTest` row figure updated 58 → 59.
- [x] 1.2 Move `MapSourceRegistry.kt`, `MapSourceSwitcher.kt`, `MapSourceSwitchUseCase.kt`,
  `MapStorageManager.kt`, `MapUpdates.kt`, `StoredMapUpdate.kt`, `MapDataRegistrar.kt`,
  `BasemapRegistrar.kt` and `BasemapDataFormat.kt` from `app/src/main/java/com/naviveylin/data/` to
  `app/src/main/java/com/naviveylin/mapsource/`, and change their `package` declaration. Verify: the nine
  files sit in the declared row and `com.naviveylin.data` holds 21 production files.
  — Done. All nine files moved; no file split or signature changed.
- [x] 1.3 Rewrite imports in every caller — `di/MapDownloadModule.kt`, `NaviVeylinApp.kt`,
  `platform/mapmanager/*`, the remaining `data` files `SettingsStorage.kt` and `StartMapResolver.kt`, and the
  `:app` unit tests in `data` and `platform/mapmanager` — and rewrite fully qualified references. Verify: the
  app unit-test sources compile and the affected suites pass.
  — Done. `:app:compileMobileDebugKotlin` and `:app:compileMobileDebugUnitTestKotlin` green; focused
  architecture run green.

## 2. Red case and declaration report

- [x] 2.1 Add `architecture/src/test/kotlin/com/naviveylin/architecture/DataMapsourceSplitTest.kt` with
  `mapsourceDomainLeavesDataForItsOwnDeclaredPackage`; on HEAD it fails because the row is undeclared and the
  files are in `data`. Verify red XML `tests="1" failures="1"` on HEAD and green `tests="1" failures="0"` after
  the move.
  — Done. Red `evidence/red-DataMapsourceSplitTest.xml`, green
  `evidence/green-DataMapsourceSplitTest.xml`.
- [x] 2.2 Update `StructureReportTest`'s declaration row figure 58 → 59. Verify: `StructureReportTest`
  green `tests="3" failures="0"` (`evidence/green-StructureReportTest.xml`).
  — Done.
- [x] 2.3 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-app-mapsource-domain-package --root .`
  from the change root and repair any refusal. Verify: no refusal.
  — Done before archiving.
- [x] 2.4 Archive the change with `openspec archive --yes` so the tree the gate measures is the tree the
  round reads.
  — Done before the gate.
