# Gate evidence stale after rebase

Branch `fix/issue-982-the-refusal-streak-counts-an-unreadable` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- after-change.log
- after-change.xml
- gate.log
- hygiene.log
- measure.log
- mutation-982-1.log
- mutations-check.log
- red-on-HEAD.log
- red-on-HEAD.xml
- structural-checks.log
