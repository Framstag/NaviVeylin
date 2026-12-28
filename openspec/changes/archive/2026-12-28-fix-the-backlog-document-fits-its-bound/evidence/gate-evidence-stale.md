# Gate evidence stale after rebase

Branch `fix/issue-1611-the-normative-document-is-past-its-size` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- bash_tools_check-gate-coverage.sh.xml
- bash_tools_gen-feature-list.sh_--check-classification.xml
- evidence-check.log
- green-after-fix.log
- green-after-fix.xml
- red-on-HEAD.log
- red-on-HEAD.xml
- red-probe.sh
- sensor-after-fix.log
- sensor-on-HEAD.log
- struct-checks.log
- tools_check-doc-routes.sh.xml
- tools_check-doc-values.sh.xml
- tools_check-openspec-hygiene.sh.xml
- tools_check-rule-routes.sh.xml
- tools_check-todo-references.sh.xml
- tools_mutate.sh_--mutations_tools_tests_check-doc-routes-mutations.json_--list.xml
- tools_mutate.sh_--mutations_tools_tests_check-rule-routes-mutations.json_--list.xml
- tools_tests_check-doc-routes-selftest.sh.xml
- tools_tests_check-doc-values-selftest.sh.xml
- tools_tests_check-openspec-hygiene-selftest.sh.xml
- tools_tests_check-rule-routes-selftest.sh.xml
