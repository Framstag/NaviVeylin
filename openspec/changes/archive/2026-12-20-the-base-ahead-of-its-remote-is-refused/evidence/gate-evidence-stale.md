# Gate evidence stale after rebase

Branch `fix/issue-1463-a-base-that-carries-an-unpublished-landi` was rebased onto `b1a54776ce7ce7d4dc17c2ba9f56b4f3ebd0ba79` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- after-change.log
- after-change.xml
- bash_tools_gen-feature-list.sh_--check-classification.xml
- bash_tools_loop_tests_loop-mutations.sh_--check.xml
- fast-tier.log
- gate.log
- gate-red.log
- gate-run-2570256.log
- gate-waiver.md
- mutation-1463-1.log
- red-on-HEAD.log
- red-on-HEAD.xml
- tools_check-doc-routes.sh.xml
- tools_check-doc-values.sh.xml
- tools_check-openspec-hygiene.sh.xml
- tools_check-portability.sh.xml
- tools_check-rule-routes.sh.xml
- tools_check-todo-references.sh.xml
- tools_issues_tests_issue-tooling-selftest.sh.xml
- tools_loop_tests_loop-mutations-selftest.sh.xml
- tools_loop_tests_loop-selftest.sh_--case_driver#everyCaseDeclaresTheFilesItCanRe.xml
- tools_loop_tests_loop-selftest.sh_--case_run#theBaseAheadOfItsRemoteIsRefused-run2570256.xml
- tools_loop_tests_loop-selftest.sh_--case_run#theBaseAheadOfItsRemoteIsRefused.xml
- tools_loop_tests_loop-selftest.sh_--from-git_56b4b219de31e2c574a9eea28efbbdb2f25.xml
- tools_loop_tests_loop-selftest.sh_--from-git_b43d8cc280035965b0c478e5e8b925e0adc.xml
- tools_loop_tests_loop-selftest.sh_--from-git_b493e054c735e984457ca6d13ab9d4f5314.xml
- tools_loop_tests_loop-selftest.sh_--from-git_c61b1914534041ecb61a43adaad644ad31c.xml
- tools_loop_tests_loop-selftest.sh_--from-git_d2636fd8649a7341c7d67f4628bd5d9bbb6.xml
- tools_loop_tests_loop-selftest.sh_--from-git_f3b951605d1ca93005d6441ff865953ac5a.xml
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
