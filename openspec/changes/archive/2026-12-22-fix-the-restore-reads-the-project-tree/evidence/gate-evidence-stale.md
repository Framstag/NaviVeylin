# Gate evidence stale after rebase

Branch `fix/issue-1495-the-outside-write-restore-reads-its-path` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- after-change.log
- after-change.xml
- base-red-tier-fast.log
- evidence-check.log
- focused-cases.log
- gate.log
- gate-red.log
- measure.log
- mutation-1495-1.log
- red-on-HEAD.log
- red-on-HEAD.xml
- structural-checks.log
