# Proposal — the item boundary re-runs the pre-screen and replaces the queue

- LOOP-ROUTE: guidelines/Backlog.md §7

## Why

**Root cause.** The run's queue is written once, by the pre-screen at the start; the item loop's only further pass
runs when the queue is empty and at most once (`queue_passes -lt 2`) — `tools/loop/run.sh:1031-1040` on base
`7c0e540683da520ad0ee73d7c85fd809e33130e7`. The boundary feeds `tick` only the items `tools/loop/poll.sh` reports as
moved, and `tools/loop/core/Tick.java` only reorders the queue it already holds; `tools/loop/state.sh:561`
(`cmd_queue`) is the only writer that replaces `.queue`. An item whose decision is answered, a newly filed item or one
whose blocked-by edge clears during a run is therefore not in `.queue` and waits for the next run.

**Evidence, verified against the tree (issue #1471).** On base `7c0e540683da`, `tools/loop/run.sh:1031-1040` gates the
second pre-screen pass on an empty queue and `queue_passes -lt 2`, and line `tools/loop/run.sh:1038` is the call that pass makes. The
item's own measurement (2026-12-16, recorded on #1426) counted seventeen retried items and eleven answered decisions
landing while a run was going and none reaching it; re-taken 2026-12-18, #943 and #1432 answered at 14:0x and #1459
filed at 13:44 all waited for the next run.

**The red test.** `run#anItemAnsweredMidRunIsWorkedByTheSameRun` in `tools/loop/tests/cases/run-9.sh` runs the real
loop over a two-item budget with two eligible items queued at the start and a third held as a decision; the first
item's worker answers the held decision. Without a boundary pre-screen the second item worked is the queue head that
was already waiting (`21 24`); the case requires the answered item (`21 22`) and two worker prompts. On the base it is
red (`tests=1 failures=1`, `evidence/red-on-HEAD.xml`).

**The owning capability and the owning section.** The capability is `agent-issue-loop`
(`openspec/specs/agent-issue-loop/spec.md`); the guideline section is section 7 of `guidelines/Backlog.md`, which indexes the
loop's procedure and the queue's boundary.

## What Changes

- `tools/loop/run.sh` — the item loop removes the one-shot empty-queue pass and calls the pre-screen at every item
  boundary through `prescreen-arm.sh`'s `pre_screen`, after the item has been recorded and before the next tick; the
  queue writer replaces `.queue` with the new reading, the deadline/bound-cut guard (`tools/loop/run.sh:1032` on the base) is
  kept, and a boundary whose remaining time cannot pay the pre-screen's recorded cost is not started.
- `tools/loop/loop.conf` — `LOOP_PRESCREEN_BOUNDARY_SECONDS=105` beside `LOOP_ITEM_FLOOR_MINUTES`, recording the
  measured 1m45s per-boundary cost (1.5 % of the 65-minute item floor).
- `tools/loop/tests/cases/run-9.sh`, `tools/loop/tests/loop-case-index.sh` — the guard case and its dispatch arm.
- `tools/loop/tests/loop-mutations.sh` — record `1471.1`, which skips the boundary pre-screen, so the guard is proven
  able to fail.
- `tools/loop/layout.tsv` — the bounds the growth moves (`run.sh`, `tests/cases/run-9.sh`,
  `tests/loop-case-index.sh`) with their reasons.
- `guidelines/Backlog.md` section 7 — one paragraph recording the boundary re-reading and its recorded cost.
- `openspec/changes/the-item-boundary-re-runs-the-pre-screen/specs/agent-issue-loop/spec.md` — one ADDED requirement
  and its one scenario, naming the guard case.

surface: 1 engine boundary call site, 1 configuration key, 1 guard case plus its dispatch arm and mutation record, 3
layout bounds, 1 guideline paragraph, 1 spec requirement — `./tools/look.sh 'prescreen.sh|queue_passes|item boundary'
--path tools/loop/run.sh` and `bash tools/check-change-readiness.sh
openspec/changes/the-item-boundary-re-runs-the-pre-screen`.
