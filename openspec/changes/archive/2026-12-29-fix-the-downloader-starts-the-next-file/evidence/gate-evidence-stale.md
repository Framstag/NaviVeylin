# Gate evidence stale after rebase

Branch `fix/issue-1799-the-downloader-waits-for-each-concurrent` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- gate-coverage-attribution.md
- gate.log
- gate-red.log
- gate-RepositoryDownloadTest.xml
- gate-step-check-gate-coverage.xml
- gate-step-gradlew-test.xml
- green-RepositoryDownloadTest.xml
- green-run.log
- red-on-HEAD.log
- red-RepositoryDownloadTest.xml
- revert-check-green.log
- revert-check-red.log
