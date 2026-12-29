# Gate evidence stale after rebase

Branch `fix/issue-1531-the-leftover-patch-carries-every-untrack` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- after-change.log
- after-change.xml
- gate-loop-mutations-selftest.xml
- gate-red.log
- mutation-1531-1.log
- red-on-HEAD.log
- red-on-HEAD.xml
- structural-checks.log
