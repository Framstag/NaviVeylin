# Gate evidence stale after rebase

Branch `fix/issue-1664-app-platform-map-s-overlay-half-leaves-t` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- green-MapOverlaySplitTest.xml
- green-MapStateSplitTest.xml
- green-StructureReportTest.xml
- red-MapOverlaySplitTest.xml
