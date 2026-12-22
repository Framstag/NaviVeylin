# Gate evidence stale after rebase

Branch `fix/issue-1540-a-kept-branch-that-does-not-replay-onto` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- bash_tools_gen-feature-list.sh_--check-classification.xml
- bash_tools_loop_tests_loop-mutations.sh_--check.xml
- gate.log
- mutation-1540-1.log
- red-on-HEAD.log
- red-on-HEAD.xml
- structural-check-bash-syntax.log
- structural-check-bound.log
- structural-check-case-declarations.log
- structural-check-case-names.log
- structural-check-doc-routes.log
- structural-check-doc-values.log
- structural-check-evidence.log
- structural-check-openspec-hygiene.log
- structural-check-portability.log
- structural-check-rule-routes.log
- structural-check-todo-references.log
- structural-classification.log
- tools_check-doc-routes.sh.xml
- tools_check-doc-values.sh.xml
- tools_check-openspec-hygiene.sh.xml
- tools_check-portability.sh.xml
- tools_check-rule-routes.sh.xml
- tools_check-todo-references.sh.xml
- tools_issues_tests_issue-tooling-selftest.sh.xml
- tools_loop_tests_loop-mutations-selftest.sh.xml
- tools_loop_tests_loop-selftest.sh_--case_driver#everyCaseDeclaresTheFilesItCanRe.xml
- tools_loop_tests_loop-selftest.sh_--from-git_a4f676c0276b66cc2ffd2b05f81bb3b60cc.xml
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
- tools_tests_check-portability-selftest.sh.xml
- tools_tests_check-rule-routes-selftest.sh.xml
- tools_tests_mutate-selftest.sh.xml
