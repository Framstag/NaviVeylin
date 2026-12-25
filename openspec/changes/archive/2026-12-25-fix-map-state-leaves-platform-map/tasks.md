# Tasks — the map-state half leaves com.naviveylin.platform.map

Item #1661. Parent capabilities: `package-structure` (*A row's extent is bounded*, *An undeclared package fails
by default*) and `architecture-test-suite` (*The baseline is shrink-only*, *A green run reports what it
verified*).

LOOP-ROUTE: guidelines/Structure.md §5

## 1. Declare the new row and move the ten files

- [x] 1.1 Add `app  com.naviveylin.mapstate  platform  -  concept,port` to `architecture/structure.tsv`
  beside the remaining `com.naviveylin.platform.map` row, and record the migration in the comment block.
  Verify: the declaration reads 60 rows and the structure check passes.
  — Done. Row added; comment records 59 → 60; `StructureReportTest` row figure updated 59 → 60.
- [x] 1.2 Move `MapCanvasUiState.kt`, `MapCanvasViewModel.kt`, `MapCanvasViewModelCamera.kt`,
  `MapCanvasViewModelFollow.kt`, `MapCanvasViewModelFollowWiring.kt`, `MapCanvasViewModelMapInit.kt`,
  `MapCanvasViewModelPoi.kt`, `MapCanvasViewModelRoute.kt`, `MapCanvasViewModelSearch.kt` and
  `MapCanvasViewModelSettings.kt` from `app/src/main/java/com/naviveylin/platform/map/` to
  `app/src/main/java/com/naviveylin/mapstate/`, and change their `package` declaration. Verify: the ten
  files sit in the declared row and `com.naviveylin.platform.map` holds 34 production files.
  — Done. All ten files moved; no file split or signature changed; `mapstate` holds 10 production files.
- [x] 1.3 Rewrite imports and fully qualified references in every caller — the remaining `platform.map`
  sources, the `:app` unit tests, the support test helpers and the comments naming the moved declarations —
  and add the remaining `platform.map` imports the moved files still need. Verify: the app, auto and core
  main and unit-test sources compile.
  — Done. All three modules' main and unit-test compilation green; `MapCanvasViewModel.kt` and
  `MapCanvasViewModelSearch.kt` keep `platform.map.MapRenderer` / `platform.map.verifiedAreaFit` fully
  qualified so the `hosts several features` rule sees one feature import.

## 2. Red case, declaration report and evidence

- [x] 2.1 Add `architecture/src/test/kotlin/com/naviveylin/architecture/MapStateSplitTest.kt` with
  `mapStateHalfLeavesPlatformMapForItsOwnDeclaredPackage`; on HEAD it fails because the row is undeclared and
  the files are in `platform.map`. Verify red XML `tests="1" failures="1"` on HEAD and green
  `tests="1" failures="0"` after the move.
  — Done. Red `evidence/red-MapStateSplitTest.xml`, green `evidence/green-MapStateSplitTest.xml`.
- [x] 2.2 Update `StructureReportTest`'s declaration row figure 59 → 60 and `SonarComplexityTest`'s two
  moved file paths. Verify: `:architecture:test` green;
  `evidence/green-StructureReportTest.xml` `tests="3" failures="0"`,
  `evidence/green-SonarComplexityTest.xml` `tests="1" failures="0"`).
  — Done. `:architecture:test` green across the module.
- [x] 2.3 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-map-state-leaves-platform-map --root .`
  from the change root and repair any refusal. Verify: no refusal.
  — Done before archiving.
- [x] 2.4 Archive the change with `openspec archive --yes` so the tree the gate measures is the tree the
  round reads.
  — Done before the gate.
