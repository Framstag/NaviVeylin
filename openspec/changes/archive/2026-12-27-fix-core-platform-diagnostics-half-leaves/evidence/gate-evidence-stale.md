# Gate evidence stale after rebase

Branch `fix/issue-1747-core-com-naviveylin-core-platform-is-0-2` was rebased onto `667a57ae0f1f0677acc4e2c200e328d7a51eb60b` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- green-CorePlatformDiagnosticsSplitTest.xml
- red-CorePlatformDiagnosticsSplitTest.xml
