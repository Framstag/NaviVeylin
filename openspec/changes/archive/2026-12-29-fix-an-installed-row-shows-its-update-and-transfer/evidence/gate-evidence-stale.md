# Gate evidence stale after rebase

Branch `fix/issue-1792-the-installed-map-tree-shows-neither-an` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- green-forced-TEST-MapManagerInstalledUpdateRowTest.xml
- green-TEST-MapManagerInstalledUpdateRowTest.xml
- mutation-TEST-MapManagerInstalledUpdateRowTest.xml
- red-TEST-MapManagerInstalledUpdateRowTest.xml
