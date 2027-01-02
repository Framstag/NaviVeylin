# Gate evidence stale after rebase

Branch `fix/issue-1620-vocabulary-drift-misplaced-term-1-term-s` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- after-change.log
- after-change.xml
- destination-term-probe.sh
- focused-tests.log
- gate-bash_tools_check-gate-coverage.sh.xml
- gate-bash_tools_gen-feature-list.sh_--check-classification.xml
- gate-gradlew_:app:assembleMobileDebug_--no-build-cache.xml
- gate-gradlew_test_-PforceTests_-PjvmTestsOnly_--no-build-cache.xml
- gate-tools_check-doc-routes.sh.xml
- gate-tools_check-openspec-hygiene.sh.xml
- gate-tools_tests_check-openspec-hygiene-selftest.sh.xml
- measure.log
- red-on-HEAD.log
- red-on-HEAD.xml
- structural-checks.log
