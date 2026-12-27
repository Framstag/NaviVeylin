# Gate evidence stale after rebase

Branch `fix/issue-1748-the-device-probe-answers-on-presence-alo` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- check-case-names.log
- check-classification.log
- check-doc-routes.log
- check-gate-coverage.log
- check-openspec-hygiene.log
- check-rule-routes.log
- device-surface-probe.sh
- driver-case-files.log
- driver-engine-bound.log
- evidence-check.log
- gate-fast-tier.xml
- gate-loop-mutations-selftest.xml
- gate-red-attribution.txt
- gate-red.log
- green-on-change.log
- green-on-change.xml
- mutation-1748.1.log
- red-on-HEAD.log
- red-on-HEAD.xml
