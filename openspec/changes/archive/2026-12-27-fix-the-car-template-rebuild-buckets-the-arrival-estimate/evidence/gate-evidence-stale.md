# Gate evidence stale after rebase

Branch `fix/issue-40-the-car-template-rebuild-rate-is-still-b` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- after-change.log
- after-change.xml
- car-nav-card.png
- car-nav.logcat.txt
- gate-red-attribution.txt
- gate-red.log
- red-on-HEAD.log
- red-on-HEAD.xml
