# Proposal — the map-canvas half leaves com.naviveylin.platform.map for its own declared package

## Why

Item #1662 reports that `com.naviveylin.platform.map` still holds the map's drawing half: the Compose screen
and its bands, the renderer and its render path, the follow blit and the tile cache. The package was
measured at 44 production files against the `ROW_EXTENT_CEILING` of 15 (`tools/sensors/metrics/package-cohesion.sh`),
with coherence 0.864 over 38-of-44 (issue #1637). The state, overlay and search/address children (items
#1661, #1664 and #1657) have landed and left 20 files; the fifteen canvas files are the largest remaining
uninterrupted mechanism and the one with the fewest inbound edges from the other child splits.

The fifteen files are `MapCanvasScreen.kt`, `MapCanvasScreenChromeBand.kt`, `MapCanvasScreenContent.kt`,
`MapCanvasScreenModalBands.kt`, `MapCanvasScreenParts.kt`, `MapCanvasMapBand.kt`,
`MapCanvasFollowDisplay.kt`, `MapCanvasDisplayActions.kt`, `MapRenderer.kt`,
`MapRendererRenderPath.kt`, `FollowBlitRules.kt`, `FitVerification.kt`, `MapDaylightApplier.kt`,
`TileCache.kt` and `MiniMap.kt`. Each draws or decides how to draw; none owns state. They are Android-,
Compose- and libosmscout-bound, so their declared kind is `platform`.

The red case is
`architecture/src/test/kotlin/com/naviveylin/architecture/MapCanvasSplitTest.kt#mapCanvasHalfLeavesPlatformMapForItsOwnDeclaredPackage`:
on HEAD it fails because `com.naviveylin.mapcanvas` is undeclared and the fifteen files still sit in
`com.naviveylin.platform.map` (`evidence/red-MapCanvasSplitTest.xml`, `tests="1" failures="1"`).

## What Changes

- Move the fifteen production files from `app/src/main/java/com/naviveylin/platform/map/` to
  `app/src/main/java/com/naviveylin/mapcanvas/`, and change their `package` declaration to
  `com.naviveylin.mapcanvas`.
- Declare `app  com.naviveylin.mapcanvas  platform  -  concept,port,feature/map` in
  `architecture/structure.tsv` beside the remaining `com.naviveylin.platform.map` row, and record the
  migration in the comment block. The row set goes 62 → 63 — one row split into two, not a row added.
- Retire the row-extent grant for `com.naviveylin.platform.map` from `architecture/baseline.tsv`: the move
  leaves that row with 5 production files, at or under the 15-file ceiling, so the grant cannot outlive the
  split and the migration deletes the entry its move satisfies. The outstanding-exemption figure drops
  7 → 6.
- Rewrite imports and fully qualified references in every caller — the remaining `platform.map` sources,
  the moved `mapstate` sources, the `mapoverlay` sources that read `MiniMap` and `MapRenderer`, the moved
  canvas sources that read the overlays, `ui/NavGraph.kt`, and the `:app` unit tests that stay in their
  source packages — and add the imports the moved files still need.
- Add `architecture/src/test/kotlin/com/naviveylin/architecture/MapCanvasSplitTest.kt` asserting the new row
  and the fifteen files' package, update `StructureReportTest`'s declaration row figure 62 → 63 and
  exemption figure 7 → 6, `MapStateSplitTest`'s and `MapOverlaySplitTest`'s `platform.map` production count
  20 → 5 and `SonarComplexityTest`'s three moved file paths, and update the tests that read moved source
  paths (`MapCanvasContentSizeTest`, `FollowBlitCallSiteTest`, `MapMenuBackOrderComposeTest`,
  `MarkerDisplayShiftTest`, `RoutePanelViewModelRerouteTest`'s KDoc).

No behaviour changes: the move keeps every class, function and signature, and no manifest, resource, Gradle
or native-boundary file changes. `com.naviveylin.platform.map` falls from 20 to 5 production files and its
row-extent grant is retired; the new `com.naviveylin.mapcanvas` row holds 15 files, at the ceiling, with no
exemption. No spec delta is written and `skip_specs: true` is set in `.openspec.yaml`, because the change
merges nothing into a shipped capability's contract.

## Impact

- Declaration: `architecture/structure.tsv` (one new row and its comment), `architecture/baseline.tsv`
  (the retired `platform.map` row-extent grant and its migration note).
- Moved sources: `app/src/main/java/com/naviveylin/mapcanvas/*.kt` (fifteen files).
- Import updates: `app/src/main/java/com/naviveylin/platform/map/`,
  `app/src/main/java/com/naviveylin/mapstate/`, `app/src/main/java/com/naviveylin/mapoverlay/`,
  `app/src/main/java/com/naviveylin/ui/NavGraph.kt`, and the `:app` unit tests under
  `app/src/test/java/com/naviveylin/platform/map/` and `app/src/test/java/com/naviveylin/ui/settings/`.
- Tests: `architecture/src/test/kotlin/com/naviveylin/architecture/MapCanvasSplitTest.kt` added,
  `StructureReportTest.kt`, `StructureBaselineTest.kt` (own-tree figure), `SonarComplexityTest.kt`,
  `MapStateSplitTest.kt`, `MapOverlaySplitTest.kt` and the path-reading `:app` tests updated.
- Rollback: revert the one commit; the declaration, baseline entry, moved files and imports move together.
