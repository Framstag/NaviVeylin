# Gate evidence stale after rebase

Branch `fix/issue-1844-a-sleep-shaped-tool-call-refreshes-the-s` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- check-case-names.log
- check-doc-routes.log
- check-openspec-hygiene.log
- check-rule-routes.log
- check-todo-references.log
- feature-list.log
- gate-coverage.log
- gate-red.log
- gate-red-repairs.md
- green-after-fix.log
- pre-case-names-selftest.log
- pre-classification.log
- pre-gate-coverage.log
- pre-hygiene-selftest.log
- pre-issue-tooling.log
- pre-mutate-selftest.log
- pre-mutations-check.log
- pre-mutations-selftest.log
- pre-portability.log
- pre-portability-selftest.log
- red-driver-everyPrintOnlySiteIsConverted.xml
- red-on-HEAD.log
