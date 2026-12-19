# Proposal — a boundary whose reading cannot be taken keeps its queue

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Root cause.** `tools/loop/run.sh:1050` ran the mid-run pre-screen as `bash "$LOOP_DIR/prescreen.sh" >&2 || true`
and discards its exit status, while `tools/loop/prescreen-arm.sh:25-41` (`pre_screen`) returns that status and
`pre_screen_verdict` (`tools/loop/prescreen-arm.sh:56-93`) consumes it only at the run's start. An outage at the item
boundary therefore leaves the queue empty and the run ends on `queue empty`, indistinguishable from a taken reading
that found nothing, and `tools/loop/state-queue.sh:165-200` (`cmd_queue`) has no state for "the reading could not be taken".

**Evidence, verified against the tree (issue #1472).** The red case
`run#aBoundaryWithoutAReadingKeepsItsQueue` fails on base `72db74f11190efe5193521b15b711c7873e57a07` with the guard
absent: `the boundary reading's failure is recorded on the run: expected 'true', got 'false'` — XML
`tests="1" failures="1"` (`2026-12-19T08:17:33Z`), `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`.
Without the guard, the failed boundary pre-screen leaves `.run.prescreen` absent and the run stops on `queue empty`
instead of naming the reading that failed.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the loop run's behaviour;
`guidelines/Backlog.recipes.md` section 7d "Refusals, records and the landing" carries the paragraph this change adds.

**Surface counted before the plan.**
surface: 1 case added, 1 index row added, 4 engine files edited (`prescreen-arm.sh`, `run.sh`, `state-run.sh`, `state.sh`), 2
`shared.tsv` rows realigned (`pre_screen_boundary` added, `LOOP_STOP` readers reconciled with `prescreen-arm.sh`), 5
layout rows realigned, 1 mutation row added, 1 guideline section updated — 
`tools/look.sh 'pre_screen_boundary|prescreen-failed|pre_screen_verdict|queue_passes|prescreen\.sh" >&2' --path tools/loop`
(10 matches in 4 files before the fix; the added case names are 3 matches in 2 files).

**The single fix.** A new `pre_screen_boundary` in `tools/loop/prescreen-arm.sh` keeps `pre_screen`'s status: a taken
reading (exit 0, or `LOOP_STOP` for nothing eligible) proceeds as before; any other status is recorded through
`state.sh prescreen-failed <status>` as `.run.prescreen.failed` and `.run.prescreen.status` without touching
`.queue`, and the run stops with a reason naming the pre-screen at the item boundary and its exit status. The
recorded decision on #1472 requires the new shared name and the `LOOP_STOP` reader set to be declared in
`tools/loop/shared.tsv` beside the code that introduces them.
