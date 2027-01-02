# Gate evidence stale after rebase

Branch `fix/issue-1864-the-parked-submodule-patch-reads-git-dif` was rebased onto `b18cae8cd4cc3e40a8abe00f54fceedcd2e3b00f` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- green-after-fix.log
- measure.log
- red-on-HEAD.log
