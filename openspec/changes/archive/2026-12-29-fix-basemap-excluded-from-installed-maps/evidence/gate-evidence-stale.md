# Gate evidence stale after rebase

Branch `fix/issue-1790-the-basemap-directory-is-listed-as-an-in` was rebased onto `3a54da2c9ef5fb9136887e58016c748340efdca6` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- TEST-MapManagerBasemapExclusionTest-mutation.xml
- TEST-MapManagerBasemapExclusionTest-red.xml
- TEST-MapManagerBasemapExclusionTest.xml
