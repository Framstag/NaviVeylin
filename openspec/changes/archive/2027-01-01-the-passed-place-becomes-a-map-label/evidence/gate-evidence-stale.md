# Gate evidence stale after rebase

Branch `fix/issue-1825-the-passing-place-sits-in-the-instructio` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- gate-bash_tools_check-gate-coverage.sh.xml
- gate-bash_tools_gen-feature-list.sh_--check-classification.xml
- gate-gate.log
- gate-gradlew_:app:assembleMobileDebug_--no-build-cache.xml
- gate-gradlew_test_-PforceTests_-PjvmTestsOnly_--no-build-cache.xml
- gate-tools_check-compose-sandbox-rule.sh.xml
- gate-tools_check-doc-routes.sh.xml
- gate-tools_check-doc-values.sh.xml
- gate-tools_check-openspec-hygiene.sh.xml
- gate-tools_check-rule-routes.sh.xml
- gate-tools_check-todo-references.sh.xml
- gate-tools_mutate.sh_--mutations_tools_tests_check-doc-routes-mutations.json_--list.xml
- gate-tools_mutate.sh_--mutations_tools_tests_check-rule-routes-mutations.json_--list.xml
- gate-tools_tests_check-compose-sandbox-rule-selftest.sh.xml
- gate-tools_tests_check-doc-routes-selftest.sh.xml
- gate-tools_tests_check-doc-values-selftest.sh.xml
- gate-tools_tests_check-openspec-hygiene-selftest.sh.xml
- gate-tools_tests_check-rule-routes-selftest.sh.xml
- red-on-HEAD-core.log
- revert-check-1.3-1.5-core-green.xml
- revert-check-1.3-core-red.xml
- revert-check-1.4-core-red.xml
- revert-check-1.5-core-red.xml
- revert-check-2.4-4.2-auto-green-navigation.NavigationTemplateMapperTest.xml
- revert-check-2.4-4.2-auto-green-surface.RoutePoiLabelTest.xml
- revert-check-2.4-auto-red.xml
- revert-check-3.2-app-green-mapoverlay.RoutePoiLabelOverlayTest.xml
- revert-check-3.2-app-green-service.CarHintContentTest.xml
- revert-check-3.2-app-green-ui.navigation.NextTurnOverlayTest.xml
- revert-check-3.2-app-red.xml
- revert-check-4.2-auto-red.xml
