# Gate evidence stale after rebase

Branch `fix/issue-1507-a-request-the-run-recorded-as-request-op` was rebased onto `301f55680e48888ba40d175f5048562ea69083ac` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- after-change.log
- after-change.xml
- evidence-check.log
- focused-cases.log
- gate-red.log
- mutation-1507-1.log
- red-on-HEAD.log
- red-on-HEAD.xml
- structural-checks.log
