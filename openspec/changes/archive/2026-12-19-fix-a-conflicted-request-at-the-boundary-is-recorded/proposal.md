# Proposal — a conflicted request at the boundary is recorded

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Root cause.** The item boundary (`tools/loop/run.sh:1044-1053`) re-runs the pre-screen and asks the tick for the
next item, but it never reads the open requests' `mergeable` state. A request that the base moved under reads
`CONFLICTING` and is named only when an item's own close asks the forge (`tools/loop/close-arm.sh:171`,
`forge-merge-refused`), so a standing conflicting request is absent from the run's record: its number, head and
reading are not written down at the boundary.

**Evidence, verified against the tree (issue #1493).** `tools/loop/close-arm.sh:171` emits `forge-merge-refused` only
for the item the close arm asked about, and on the base `tools/loop/run.sh:1050-1051` called only
`pre_screen_boundary` and `escalate_prescreen_decisions` at the boundary; with the change line 1051 calls
`boundary_record_conflicted_requests`. The red case `run#aConflictedRequestAtTheBoundaryIsRecorded` fails on
base `0e50bfa9a56e73264426e65375be601815309571` with the record absent: `the boundary records the conflicting
request's number: expected '42', got ''` — XML `tests="1" failures="1"` (`2026-12-19T16:24:30Z`),
`evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the loop run's behaviour;
`guidelines/Backlog.recipes.md` section 7d "Refusals, records and the landing" carries the paragraph this change adds.

**Surface counted before the plan.**
surface: 1 case added, 1 index row added, 2 engine files edited (`close-arm.sh`, `run.sh`), 1 event row added
(`pr-conflicted`), 1 `shared.tsv` row added, 4 layout rows realigned (`close-arm.sh`, `run.sh`,
`tests/cases/run-9.sh`, `tests/loop-case-index.sh`), 1 mutation row added, 1 mutation record realigned (`892.1`, the
`run.sh` bound), 1 guideline section updated —
`tools/look.sh 'pr-conflicted|boundary_record_conflicted_requests|CONFLICTING' --path tools/loop`
(19 matches in 8 files after the fix).
