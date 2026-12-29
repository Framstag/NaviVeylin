# Gate evidence stale after rebase

Branch `fix/issue-1504-two-loop-cases-fail-under-the-full-fast` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- after-restore.log
- evidence-check.log
- focused-cases.log
- gate-attribution.log
- gate-red.log
- red-on-HEAD.log
- structural-checks.log
