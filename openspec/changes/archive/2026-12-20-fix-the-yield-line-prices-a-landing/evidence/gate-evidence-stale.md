# Gate evidence stale after rebase

Branch `fix/issue-1077-the-report-s-yield-line-counts-how-items` was rebased onto `a43fed3331913f80f31793471de416462dcb6a9d` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- gate-failure-diagnosis.md
- gate.log
- gate-pass.log
- gate-selftest-fast.xml
- green-cases.log
- green-final.log
- green-final.xml
- measure.log
- mutation-1077-1.log
- red-on-HEAD.log
- red-on-HEAD.xml
