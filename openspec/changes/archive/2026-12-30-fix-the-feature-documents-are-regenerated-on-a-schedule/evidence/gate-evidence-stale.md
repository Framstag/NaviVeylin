# Gate evidence stale after rebase

Branch `fix/issue-99-regenerating-the-feature-documents-is-a` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- bash_tools_check-gate-coverage.sh.xml
- bash_tools_gen-feature-list.sh_--check-classification.xml
- check-case-names.log
- check-doc-routes.log
- check-feature-list-schedule.log
- check-gate-coverage.log
- check-openspec-hygiene.log
- check-rule-routes.log
- check-todo-references.log
- evidence-check.log
- green-suite.log
- measure.txt
- recheck.log
- red-on-base.log
- structural-checks.log
- tools_check-action-runtimes.sh.xml
- tools_check-case-names.sh.xml
- tools_check-doc-routes.sh.xml
- tools_check-doc-values.sh.xml
- tools_check-openspec-hygiene.sh.xml
- tools_check-rule-routes.sh.xml
- tools_check-sonar-workflow.sh.xml
- tools_check-todo-references.sh.xml
- tools_mutate.sh_--mutations_tools_tests_check-doc-routes-mutations.json_--list.xml
- tools_mutate.sh_--mutations_tools_tests_check-rule-routes-mutations.json_--list.xml
- tools_tests_check-action-runtimes-selftest.sh.xml
- tools_tests_check-case-names-selftest.sh.xml
- tools_tests_check-doc-routes-selftest.sh.xml
- tools_tests_check-doc-values-selftest.sh.xml
- tools_tests_check-openspec-hygiene-selftest.sh.xml
- tools_tests_check-rule-routes-selftest.sh.xml
- tools_tests_check-sonar-workflow-selftest.sh.xml
- tools_tests_ci-vcpkg-cache-selftest.sh.xml
- tools_tests_gen-feature-list-selftest.sh.xml
