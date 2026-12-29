# Gate evidence stale after rebase

Branch `fix/issue-1815-a-staged-index-that-disagrees-with-head` was rebased onto `3a54da2c9ef5fb9136887e58016c748340efdca6` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- after-change.log
- after-change.xml
- red-on-HEAD.log
- red-on-HEAD.xml
