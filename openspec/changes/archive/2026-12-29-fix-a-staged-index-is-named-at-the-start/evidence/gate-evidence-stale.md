# Gate evidence stale after rebase

Branch `fix/issue-1815-a-staged-index-that-disagrees-with-head` was rebased onto `ca8870e2ee68a2b2d8274e7d879b6ef47e9c879f` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- after-change.log
- after-change.xml
- red-on-HEAD.log
- red-on-HEAD.xml
