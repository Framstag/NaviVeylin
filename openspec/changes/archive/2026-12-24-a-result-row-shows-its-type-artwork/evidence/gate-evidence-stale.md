# Gate evidence stale after rebase

Branch `fix/issue-1326-a-phone-search-result-row-draws-a-flat-b` was rebased onto `e4f1c5bffe3460cf4fd2d5496be80d889f85b83e` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- TEST-ResultMarkingsTest.green.xml
- TEST-SearchResultRowArtworkRasterTest.green.xml
- TEST-SearchResultRowArtworkRasterTest.mutation.xml
- TEST-SearchResultRowArtworkRasterTest.red-on-head.xml
- TEST-SearchResultRowComposeTest.green.xml
- TEST-SearchRowIconsTest.green.xml
- TEST-SearchRowIconsTest.mutation.xml
