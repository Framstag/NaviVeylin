# Gate evidence stale after rebase

Branch `fix/issue-1815-a-staged-index-that-disagrees-with-head` was rebased onto `cc04595a593e5618a09cecc566f603e9e8ebc5ab` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- after-change.log
- after-change.xml
- red-on-HEAD.log
- red-on-HEAD.xml
