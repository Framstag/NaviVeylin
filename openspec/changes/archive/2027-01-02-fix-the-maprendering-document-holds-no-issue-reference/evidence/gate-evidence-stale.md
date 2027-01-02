# Gate evidence stale after rebase

Branch `fix/issue-1768-the-normative-document-carries-rationale` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- evidence-check.log
- gate.log
- green-after-fix.log
- green-after-fix.xml
- red-on-HEAD.log
- red-on-HEAD.xml
- red-probe.sh
- sensor-after-fix.log
- sensor-on-HEAD.log
- struct-checks.log
