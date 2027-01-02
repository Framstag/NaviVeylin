# Gate evidence stale after rebase

Branch `fix/issue-1907-the-layout-row-s-owns-column-is-taken-wh` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- after-change.log
- gate-red.log
- red-on-HEAD.log
- red-on-HEAD.xml
- revert-check.log
- worktree-group.log
