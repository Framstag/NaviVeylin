# Gate evidence stale after rebase

Branch `fix/issue-1452-end-item-lands-an-item-whose-branch-does` was rebased onto `31f3d0a74ef3dd302743c41ff641ac9889c6b99b` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- after-change.log
- after-change.xml
- focused-cases.log
- focused-cases.xml
- measure.log
- mutation-1452-1.log
- red-on-HEAD.log
- red-on-HEAD.xml
- reproduction-clean.log
- reproduction-clean.xml
