# Gate evidence stale after rebase

Branch `fix/issue-1737-a-tier-b-item-s-change-documents-are-res` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- mutation-1737.log
- selftest-kept-patch.log
- selftest-repair-entry.log
