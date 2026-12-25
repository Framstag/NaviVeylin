# Tasks — the map-overlay half leaves com.naviveylin.platform.map

Item #1664. Parent capabilities: `package-structure` (*A row's extent is bounded*, *An undeclared package fails
by default*) and `architecture-test-suite` (*The baseline is shrink-only*, *A green run reports what it
verified*).

LOOP-ROUTE: guidelines/Structure.md §5

## 1. Declare the new row and move the fourteen files

- [x] 1.1 Add `app  com.naviveylin.mapoverlay  platform  -  concept,port` to `architecture/structure.tsv`
  beside the remaining `com.naviveylin.platform.map` row, and record the migration in the comment block.
  Verify: the declaration reads 61 rows and the structure check passes.
  — Done. Row added; comment records 60 → 61; `StructureReportTest` row figure updated 60 → 61.
- [x] 1.2 Move `LocationDetailsSheet.kt`, `PreciseLocationRequiredDialog.kt`, `LocationOptionsOverlay.kt`,
  `LocationMarkerOverlay.kt`, `RouteSegmentHighlightOverlay.kt`, `CarSessionIndicator.kt`,
  `CarSessionSurface.kt`, `CompassButton.kt`, `ZoomControls.kt`, `SpeedWidget.kt`, `StreetNamePill.kt`,
  `DescriptionLabels.kt`, `MapGestures.kt` and `MapKeyShortcuts.kt` from
  `app/src/main/java/com/naviveylin/platform/map/` to `app/src/main/java/com/naviveylin/mapoverlay/`, and
  change their `package` declaration. Verify: the fourteen files sit in the declared row and
  `com.naviveylin.platform.map` holds 20 production files.
  — Done. All fourteen files moved; no file split or signature changed; `mapoverlay` holds 14 production
  files and `platform.map` holds 20.
- [x] 1.3 Rewrite imports in every reader — the remaining `platform.map` sources, the `:app` unit tests, the
  settings-surface tests — and add the remaining `platform.map` imports the moved files still need. Verify:
  the app's main and unit-test sources compile.
  — Done. `:app:compileMobileDebugUnitTestKotlin` green; `MapCanvasMapBand`, `MapCanvasScreenChromeBand`,
  `MapCanvasScreenContent`, `MapCanvasScreenModalBands`, `MapCanvasScreenParts`, `MiniMap` and `SearchDialog`
  import the moved declarations; `LocationDetailsSheet`, `LocationMarkerOverlay` and
  `RouteSegmentHighlightOverlay` import `MiniMap` / `MapRenderer`; settings tests import from `mapoverlay`.

## 2. Verification and evidence

- [x] 2.1 Record the red case on the base tree.
  Verify: `MapOverlaySplitTest#mapOverlayHalfLeavesPlatformMapForItsOwnDeclaredPackage` fails because the row
  is missing (`evidence/red-MapOverlaySplitTest.xml`, `tests="1" failures="1"`).
  — Done. Red XML captured with `tests="1" failures="1"`.
- [x] 2.2 Run the focused green suite and copy the XMLs into `evidence/`.
  Verify: `MapOverlaySplitTest` (`tests="1" failures="0"`), `StructureReportTest` (`tests="3" failures="0"`)
  and `MapStateSplitTest` (`tests="1" failures="0"`) pass; `:architecture:test` green across the module.
  — Done. XMLs copied into `evidence/`.
- [x] 2.3 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-map-overlay-leaves-platform-map --root .`
  from the change root and repair any refusal. Verify: no refusal.
  — Done before archiving.
- [x] 2.4 Archive the change with `openspec archive --yes` so the tree the gate measures is the tree the
  round reads.
  — Done before the gate.
