# Gate evidence stale after rebase

Branch `fix/issue-1813-a-cancelled-base-run-stops-the-loop-as-i` was rebased onto `12bee1418f069d0535a6843db1dbde9111e9ada3` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- evidence-check.log
- green-on-change.log
- green-on-change.xml
- mutation-1813-1.log
- mutation-check.log
- red-on-HEAD.log
- red-on-HEAD.xml
