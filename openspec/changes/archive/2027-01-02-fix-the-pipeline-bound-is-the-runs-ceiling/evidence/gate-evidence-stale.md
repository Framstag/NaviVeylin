# Gate evidence stale after rebase

Branch `fix/issue-1629-the-change-pipeline-holds-more-requests` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- green-after-restore.log
- green-focused.log
- green-focused.xml
- red-ceiling.log
- red-ceiling.xml
- red-forge.log
- red-forge.xml
- red-mutation.log
- revert-check.log
- revert-check.xml
- sensor-selftest.log
- sensor-selftest.xml
