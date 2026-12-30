# Gate evidence stale after rebase

Branch `fix/issue-1816-a-landing-claim-is-checked-against-the-l` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- bash_tools_issues_tests_issue-tooling-selftest.sh.xml
- bash_tools_loop_tests_loop-mutations.sh_--check.xml
- bash_tools_mutate.sh_--mutations_tools_issues_tests_close-mutations.json.xml
- classification.log
- evidence-check.log
- green-cases.log
- green-issues-full.log
- green-labels.log
- green-landing-claim.log
- green-old-case.log
- mutation-check.log
- mutation-close-set.log
- mutations-1816.log
- red-issues.log
- red-loop.log
- red-on-HEAD.xml
- structural-checks.log
