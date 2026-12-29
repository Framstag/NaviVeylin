# Gate evidence stale after rebase

Branch `fix/issue-1535-the-portability-check-does-not-read-pi-s` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- check-portability.log
- cut-gate.log
- gate-check-gate-coverage.xml
- gate-check-portability-selftest.xml
- gate.log
- gate-red.log
- green-skill-surface.log
- mutation.log
- portability-suite.log
- red-on-HEAD.log
- red-on-HEAD.xml
