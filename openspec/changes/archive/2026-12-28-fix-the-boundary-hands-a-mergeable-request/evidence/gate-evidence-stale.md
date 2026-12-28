# Gate evidence stale after rebase

Branch `fix/issue-1491-the-item-boundary-re-reads-the-open-requ` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- bash_tools_check-gate-coverage.sh-08a26117a3a70e92d9c57bee72f216e49685fec3.json
- bash_tools_check-gate-coverage.sh.xml
- bash_tools_gen-feature-list.sh_--check-classification.xml
- bash_tools_loop_tests_loop-mutations.sh_--check.xml
- cut-gate.log
- gate.log
- gate-red-attribution.md
- gate-red.log
- green-on-change.log
- green-on-change.xml
- measure.log
- mutation-1491.1.log
- red-on-base.log
- red-on-base.xml
- tools_check-doc-routes.sh.xml
- tools_check-doc-values.sh.xml
- tools_check-openspec-hygiene.sh.xml
- tools_check-portability.sh.xml
- tools_check-rule-routes.sh.xml
- tools_check-todo-references.sh.xml
- tools_issues_tests_issue-tooling-selftest.sh.xml
- tools_loop_tests_loop-mutations-selftest.sh-08a26117a3a70e92d9c57bee72f216e49685fec3.json
- tools_loop_tests_loop-mutations-selftest.sh.xml
- tools_loop_tests_loop-selftest.sh_--case_driver#everyCaseDeclaresTheFilesItCanRe.xml
- tools_loop_tests_loop-selftest.sh_--from-git_740b33df5daba402d44e4b189b267380427.xml
- tools_mutate.sh_--mutations_tools_issues_tests_close-mutations.json_--list.xml
- tools_mutate.sh_--mutations_tools_issues_tests_create-mutations.json_--list.xml
- tools_mutate.sh_--mutations_tools_issues_tests_decision-question-mutations.json_.xml
- tools_mutate.sh_--mutations_tools_issues_tests_duplicates-mutations.json_--list.xml
- tools_mutate.sh_--mutations_tools_issues_tests_status-mutations.json_--list.xml
- tools_mutate.sh_--mutations_tools_tests_check-doc-routes-mutations.json_--list.xml
- tools_mutate.sh_--mutations_tools_tests_check-rule-routes-mutations.json_--list.xml
- tools_mutate.sh_--mutations_tools_tests_portability-mutations.json_--list.xml
- tools_tests_check-doc-routes-selftest.sh.xml
- tools_tests_check-doc-values-selftest.sh.xml
- tools_tests_check-openspec-hygiene-selftest.sh.xml
- tools_tests_check-portability-selftest.sh-08a26117a3a70e92d9c57bee72f216e49685fec3.json
- tools_tests_check-portability-selftest.sh.xml
- tools_tests_check-rule-routes-selftest.sh.xml
- tools_tests_mutate-selftest.sh.xml
