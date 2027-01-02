# Gate evidence stale after rebase

Branch `fix/issue-1031-a-wild-dream-can-only-be-filed-as-work-t` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- after-change.xml
- evidence-check.log
- focused-cases.log
- gate-check-openspec-hygiene.log
- measure.log
- red-on-HEAD-classify.log
- red-on-HEAD-classify.xml
- red-on-HEAD-create.log
- red-on-HEAD-create.xml
- red-on-HEAD-prescreen.log
- red-on-HEAD-prescreen.xml
- revert-check-issue.log
- revert-check-loop.log
