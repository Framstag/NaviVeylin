# Proposal — the map-overlay half leaves com.naviveylin.platform.map for its own declared package

## Why

Item #1664 reports that `com.naviveylin.platform.map` still holds far more production files than the
`ROW_EXTENT_CEILING` of 15 after the state, drawing and search children leave, and that the sheets drawn
over the map, the small controls and the gesture/key input layer are one separable subject. On this tree the
package holds 34 production files after the state split (item #1661).

The fourteen files that make up this child are `LocationDetailsSheet.kt`, `PreciseLocationRequiredDialog.kt`,
`LocationOptionsOverlay.kt`, `LocationMarkerOverlay.kt`, `RouteSegmentHighlightOverlay.kt`,
`CarSessionIndicator.kt`, `CarSessionSurface.kt`, `CompassButton.kt`, `ZoomControls.kt`, `SpeedWidget.kt`,
`StreetNamePill.kt`, `DescriptionLabels.kt`, `MapGestures.kt` and `MapKeyShortcuts.kt`. They share one
subject — what is drawn on top of the map and what input moves it — and their only readers are the remaining
`platform.map` screen files and their own unit tests. They are Compose/Android-bound, so their declared kind is
`platform`.

The red case is
`architecture/src/test/kotlin/com/naviveylin/architecture/MapOverlaySplitTest.kt#mapOverlayHalfLeavesPlatformMapForItsOwnDeclaredPackage`:
on HEAD it fails because `com.naviveylin.mapoverlay` is undeclared and the fourteen files still sit in
`com.naviveylin.platform.map` (`evidence/red-MapOverlaySplitTest.xml`, `tests="1" failures="1"`).

## What Changes

- Move the fourteen production files from `app/src/main/java/com/naviveylin/platform/map/` to
  `app/src/main/java/com/naviveylin/mapoverlay/`, and change their `package` declaration to
  `com.naviveylin.mapoverlay`.
- Declare `app  com.naviveylin.mapoverlay  platform  -  concept,port` in `architecture/structure.tsv` beside
  the remaining `com.naviveylin.platform.map` row, and record the migration in the comment block. The row
  set goes 61 → 62 — one row split into two, not a row added.
- Rewrite the imports of the remaining `platform.map` sources and their unit tests, which now read the moved
  declarations from `com.naviveylin.mapoverlay`, and add the imports the moved files still need from
  `com.naviveylin.platform.map` (`MiniMap`, `MapRenderer`).
- Update the structure report's row figure (61 → 62) and the earlier state-split test's remaining
  `platform.map` count (34 → 20).

No behaviour changes: no file is split, no declaration is renamed and no signature changes.
