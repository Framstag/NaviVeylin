# Gate evidence stale after rebase

Branch `fix/issue-1662-app-platform-map-s-canvas-half-leaves-th` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
Branch `fix/issue-961-a-fault-of-the-run-s-own-child-escalates` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- base-red-record-30ff5662.json
- base-red-record.json
- base-red-step-window.txt

- gate2-bash_tools_gen-feature-list.sh_--check-classification.xml
- gate2-failing-com.naviveylin.platform.map.CompassNeedleStrokeTest.xml
- gate2-failing-com.naviveylin.platform.map.LocationMarkerOverlayPaletteTest.xml
- gate2-failing-com.naviveylin.ui.navigation.NavigationStatusRingRasterTest.xml
- gate2-gradlew_:app:assembleMobileDebug_--no-build-cache.xml
- gate2-gradlew_test_-PforceTests_-PjvmTestsOnly_--no-build-cache.xml
- gate2-tools_check-compose-sandbox-rule.sh.xml
- gate2-tools_check-doc-routes.sh.xml
- gate2-tools_check-doc-values.sh.xml
- gate2-tools_check-openspec-hygiene.sh.xml
- gate2-tools_check-rule-routes.sh.xml
- gate2-tools_check-todo-references.sh.xml
- gate2-tools_mutate.sh_--mutations_tools_tests_check-doc-routes-mutations.json_--list.xml
- gate2-tools_mutate.sh_--mutations_tools_tests_check-rule-routes-mutations.json_--list.xml
- gate2-tools_tests_check-compose-sandbox-rule-selftest.sh.xml
- gate2-tools_tests_check-doc-routes-selftest.sh.xml
- gate2-tools_tests_check-doc-values-selftest.sh.xml
- gate2-tools_tests_check-openspec-hygiene-selftest.sh.xml
- gate2-tools_tests_check-rule-routes-selftest.sh.xml
- gate4-failing-com.naviveylin.platform.map.LocationMarkerOverlayPaletteTest.xml
- gate4-failing-com.naviveylin.platform.mapmanager.MapManagerSourceLabelTest.xml
- gate4-failing-com.naviveylin.platform.map.MapCanvasLifecycleTest.xml
- gate4-failing-com.naviveylin.platform.map.MapCanvasViewModelDarkModeTest.xml
- gate4-gate.log
- gate4-gradlew_test_-PforceTests_-PjvmTestsOnly_--no-build-cache.xml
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

