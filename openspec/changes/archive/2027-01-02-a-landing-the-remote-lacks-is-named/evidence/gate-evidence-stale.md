# Gate evidence stale after rebase

Branch `fix/issue-1464-the-run-s-report-counts-a-landing-the-re` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- after-change.log
- after-change.xml
- evidence-check.log
- focused-cases.log
- measure.log
- mutation-1464.log
- red-on-HEAD.log
- red-on-HEAD.xml
- structural-checks.log
