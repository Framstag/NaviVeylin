# Proposal — the item boundary lands what the forge will take

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Root cause.** At the item boundary `tools/loop/run.sh:1043-1052` re-runs the pre-screen and then asks the tick for
the next item, but it never re-reads the open requests: `tools/loop/state-queue.sh:45-60` counts them for the ceiling
(`loop_open_prs` through `LOOP_OPEN_PRS_CMD`), and `tools/loop/core/Tick.java:189-199` stops when that count reaches
`LOOP_MAX_IN_FLIGHT`, while landing happens only inside an item's close (`tools/loop/close-arm.sh:48`,
`forge_merge_landing`). A request that became `MERGEABLE` while the run was between items therefore keeps its slot
until an item's close, and the run stops on a ceiling the forge would already clear.

**Evidence, verified against the tree (issue #1491).** The red case `run#aBoundaryLandsWhatTheForgeWillTake` fails on
base `0e50bfa9a56e73264426e65375be601815309571` with the guard absent: `the boundary asked the forge to land the
standing request: 'pr merge 42' not found` — XML `tests="1" failures="1"` (`2026-12-19T15:40:19Z`),
`evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the loop run's behaviour;
`guidelines/Backlog.recipes.md` section 7d "Refusals, records and the landing" carries the paragraph this change adds.

**Surface counted before the plan.**
surface: 1 case added, 1 index row added, 2 engine files edited (`close-arm.sh`, `run.sh`), 2 `shared.tsv` rows
realigned (`boundary_land_requests` added, `loop_forge_reading` readers reconciled), 4 layout rows realigned
(`close-arm.sh`, `run.sh`, `tests/cases/run-9.sh`, `tests/loop-case-index.sh`), 1 mutation row added, 1 mutation
record realigned (`892.1`, the `run.sh` bound), 1 guideline section updated — `tools/look.sh 'boundary_land_requests|forge_merge_recorded|forge_merge_landing|loop_open_prs' --path tools/loop`
(14 matches in 6 files after the fix; the added case name is 3 matches in 2 files via
`tools/look.sh 'aBoundaryLandsWhatTheForgeWillTake' --path tools/loop`).

**The single fix.** `tools/loop/close-arm.sh` gains `boundary_land_requests`, which re-reads the open requests and
their per-request `mergeable`/`checks` state, calls the close's existing `forge_merge_landing` for each request the
forge will take, and `forge_merge_recorded` for a request whose merge the base already carries; `tools/loop/run.sh`
calls it at the item boundary before the tick.
