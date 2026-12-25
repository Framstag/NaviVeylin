# Tasks — the map-canvas half leaves com.naviveylin.platform.map

Item #1662. Parent capabilities: `package-structure` (*A row's extent is bounded*, *An undeclared package fails
by default*) and `architecture-test-suite` (*The baseline is shrink-only*, *A green run reports what it
verified*).

LOOP-ROUTE: guidelines/Structure.md §5

## 1. Declare the new row and move the fifteen files

- [x] 1.1 Add `app  com.naviveylin.mapcanvas  platform  -  concept,port,feature/map` to
  `architecture/structure.tsv` beside the remaining `com.naviveylin.platform.map` row, and record the
  migration in the comment block. Verify: the declaration reads 63 rows and the structure check passes.
  — Done. Row added; comment records 62 → 63; `StructureReportTest` row figure updated 62 → 63.
- [x] 1.2 Move `MapCanvasScreen.kt`, `MapCanvasScreenChromeBand.kt`, `MapCanvasScreenContent.kt`,
  `MapCanvasScreenModalBands.kt`, `MapCanvasScreenParts.kt`, `MapCanvasMapBand.kt`,
  `MapCanvasFollowDisplay.kt`, `MapCanvasDisplayActions.kt`, `MapRenderer.kt`,
  `MapRendererRenderPath.kt`, `FollowBlitRules.kt`, `FitVerification.kt`, `MapDaylightApplier.kt`,
  `TileCache.kt` and `MiniMap.kt` from `app/src/main/java/com/naviveylin/platform/map/` to
  `app/src/main/java/com/naviveylin/mapcanvas/`, and change their `package` declaration. Verify: the fifteen
  files sit in the declared row and `com.naviveylin.platform.map` holds 5 production files.
  — Done. All fifteen files moved; no file split or signature changed; `mapcanvas` holds 15 production files.
- [x] 1.3 Rewrite imports and fully qualified references in every caller — the remaining `platform.map`
  sources, the moved `mapstate` sources, the moved `mapoverlay` sources and the moved canvas sources that
  read the overlays, `ui/NavGraph.kt`, the `:app` unit tests and the comments naming the moved declarations —
  and add the imports the moved files still need. Verify: the app main and unit-test sources and the
  architecture tests compile.
  — Done. `:app:compileMobileDebugKotlin`, `:app:compileMobileDebugUnitTestKotlin` and
  `:architecture:compileTestKotlin` green.
- [x] 1.4 Retire the `com.naviveylin.platform.map` row-extent grant from `architecture/baseline.tsv` and
  record the migration in its comment block: the row now holds 5 production files, at or under the 15-file
  ceiling, so the grant cannot outlive the split. Verify: the structure check passes and the
  outstanding-exemption count drops from 7 to 6.
  — Done. Grant removed; `StructureReportTest` exemption figure updated 7 → 6.

## 2. Red case, declaration report and evidence

- [x] 2.1 Add `architecture/src/test/kotlin/com/naviveylin/architecture/MapCanvasSplitTest.kt` with
  `mapCanvasHalfLeavesPlatformMapForItsOwnDeclaredPackage`; on HEAD it fails because the row is undeclared and
  the files are in `platform.map`. Verify red XML `tests="1" failures="1"` on HEAD and green
  `tests="1" failures="0"` after the move.
  — Done. Red `evidence/red-MapCanvasSplitTest.xml`, green `evidence/green-MapCanvasSplitTest.xml`.
- [x] 2.2 Update `StructureReportTest`'s declaration row figure 62 → 63 and exemption figure 7 → 6,
  `MapStateSplitTest`'s and `MapOverlaySplitTest`'s `platform.map` production count 20 → 5 and
  `SonarComplexityTest`'s three moved file paths, and update the tests that read moved source paths.
  Verify: `:architecture:test` green; `evidence/green-StructureReportTest.xml` `tests="3" failures="0"`,
  `evidence/green-SonarComplexityTest.xml` `tests="1" failures="0"`,
  `evidence/green-MapStateSplitTest.xml` `tests="1" failures="0"`,
  `evidence/green-MapOverlaySplitTest.xml` `tests="1" failures="0"`.
  — Done. `:architecture:test` green across the module; targeted `:app` path tests green
  (`evidence/green-FollowBlitCallSiteTest.xml` `tests="2" failures="0"`,
  `evidence/green-MapCanvasContentSizeTest.xml` `tests="2" failures="0"`,
  `evidence/green-MapMenuBackOrderComposeTest.xml` `tests="3" failures="0"`,
  `evidence/green-MarkerDisplayShiftTest.xml` `tests="3" failures="0"`).
- [x] 2.3 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-map-canvas-leaves-platform-map --root .`
  from the change root and repair any refusal. Verify: no refusal.
  — Done before archiving.
- [x] 2.4 Archive the change with `openspec archive --yes` so the tree the gate measures is the tree the
  round reads.
  — Done before the gate.
