# Gate evidence stale after rebase

Branch `fix/issue-1864-the-parked-submodule-patch-reads-git-dif` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- gate-red.log
- green-after-fix.log
- green-after-fix-rebased.log
- measure.log
- measure-rebased.log
- red-on-HEAD.log
- red-on-rebased-HEAD.log
