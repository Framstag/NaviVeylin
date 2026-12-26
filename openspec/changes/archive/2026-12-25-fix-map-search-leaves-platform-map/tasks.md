# Tasks — the map-search half leaves com.naviveylin.platform.map

Item #1663. Parent capabilities: `package-structure` (*A row's extent is bounded*, *An undeclared package fails
by default*) and `architecture-test-suite` (*The baseline is shrink-only*, *A green run reports what it
verified*).

LOOP-ROUTE: guidelines/Structure.md §5

## 1. Declare the new row and move the five files

- [x] 1.1 Add `app  com.naviveylin.searchsurface  platform  -  concept,port,feature/map,feature/search` to
  `architecture/structure.tsv` beside the remaining `com.naviveylin.platform.map` and `com.naviveylin.mapstate`
  rows, and record the migration in the comment block.
  Verify: the declaration reads 63 rows and the structure check passes.
  — Done. Row added; comment records 62 → 63; `StructureReportTest` row figure updated 62 → 63.
- [x] 1.2 Move `SearchDialog.kt`, `SearchDialogPoiResults.kt`, `SearchRowIcon.kt`, `SearchRowResolvers.kt` and
  `CandidatePickerSheet.kt` from `app/src/main/java/com/naviveylin/platform/map/` to
  `app/src/main/java/com/naviveylin/searchsurface/`, and change their `package` declaration. Verify: the five
  files sit in the declared row and `com.naviveylin.platform.map` holds 15 production files.
  — Done. All five files moved; no file split or signature changed; `searchsurface` holds 5 production files.
- [x] 1.3 Rewrite imports and fully qualified references in every caller — `MapCanvasScreenModalBands.kt`,
  `ui/route/RoutePanelSearch.kt` and the `:app` unit tests that stay in their source packages — and add the
  remaining `platform.map` imports the moved files still need. Verify: the app, auto and core main and
  unit-test sources compile.
  — Done. All six compilation tasks green with the moved packages and rewritten imports; both directions
  across `searchsurface` and `platform.map` are non-mirror rows, so no sibling-platform rule fires.
- [x] 1.4 Delete the stale row-extent grant `row app	com.naviveylin.platform.map` from
  `architecture/baseline.tsv` now that the row measures 15 production files at the ceiling, and record the
  removal in the file's comment block. Verify: the structure check reports no stale-row-exemption and reads
  6 outstanding exemptions.
  — Done. Grant deleted; `StructureReportTest` exemption figure updated 7 → 6.

## 2. Red case, declaration report and evidence

- [x] 2.1 Add `architecture/src/test/kotlin/com/naviveylin/architecture/MapSearchSplitTest.kt` with
  `mapSearchHalfLeavesPlatformMapForItsOwnDeclaredPackage`; on HEAD it fails because the row is undeclared and
  the files are in `platform.map`. Verify red XML `tests="1" failures="1"` on HEAD and green
  `tests="1" failures="0"` after the move.
  — Done. Red `evidence/red-MapSearchSplitTest.xml`, green `evidence/green-MapSearchSplitTest.xml`.
- [x] 2.2 Update `StructureReportTest`'s declaration row figure 62 → 63, its exemption figure 7 → 6 and
  `MapStateSplitTest`'s and `MapOverlaySplitTest`'s remaining `platform.map` counts 20 → 15. Verify:
  `:architecture:test` green;
  `evidence/green-StructureReportTest.xml` `tests="3" failures="0"`,
  `evidence/green-MapStateSplitTest.xml` `tests="1" failures="0"`,
  `evidence/green-MapOverlaySplitTest.xml` `tests="1" failures="0"`.
  — Done. `:architecture:test` green across the module.
- [x] 2.3 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-map-search-leaves-platform-map --root .`
  from the change root and repair any refusal. Verify: no refusal.
  — Done before archiving.
- [x] 2.4 Archive the change with `openspec archive --yes` so the tree the gate measures is the tree the
  round reads.
  — Done before the gate.
