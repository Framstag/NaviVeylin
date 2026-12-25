# Gate evidence stale after rebase

Branch `fix/issue-1662-app-platform-map-s-canvas-half-leaves-th` was rebased onto `30ff5662573d97e77adebefe09caac69284d2d12` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- base-red-record.json
- base-red-step-window.txt
- gate-failing-LocationMarkerEdgeCueTest.xml
- gate-failing-LocationMarkerOverlayPaletteTest.xml
- gate-failing-LocationOptionsVoiceSwitchesTest.xml
- gate-failing-MapCanvasLifecycleTest.xml
- gate-failing-MapCanvasViewModelAvoidanceTest.xml
- gate-failing-MapCanvasViewModelDarkModeTest.xml
- gate-failing-MapCanvasViewModelSpeedWidgetTest.xml
- gate-MapCanvasSplitTest.xml
- gate-red.log
- gate-run.log
- gate-waiver-attribution.md
- green-FollowBlitCallSiteTest.xml
- green-MapCanvasContentSizeTest.xml
- green-MapCanvasSplitTest.xml
- green-MapMenuBackOrderComposeTest.xml
- green-MapOverlaySplitTest.xml
- green-MapStateSplitTest.xml
- green-MarkerDisplayShiftTest.xml
- green-SonarComplexityTest.xml
- green-StructureReportTest.xml
- red-MapCanvasSplitTest.xml
