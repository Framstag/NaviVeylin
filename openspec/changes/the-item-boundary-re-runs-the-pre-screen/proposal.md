<!-- reconstructed: 2026-12-18 from issue #1461, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# The item boundary re-runs the pre-screen, so an item answered or filed mid-run waits for the next run

## Why

- **Observed** ✗: a run's queue is written once by its pre-screen at the start; while it has items, the pre-screen is not run again, so an item whose decision is answered, a newly filed item, or one whose blocked-by edge clears during the run cannot enter the queue and waits for the next run.

- **Evidence** ⊨: 2026-12-16 measurement recorded on #1426 — seventeen retried items and eleven answered decisions landed while a run was going and none reached it; its queue was fixed at 13:28 and again at 05:37, so the items it worked were the ones screened hours earlier. Re-taken 2026-12-18: #943 and #1432 answered at 14:0x and #1459 filed at 13:44 all waited for the next run.

- **Mechanism** ⊨: `tools/loop/run.sh:1031-1040` re-runs the pre-screen only when `.queue` is empty and at most once (`queue_passes -lt 2`); `tools/loop/run.sh:1051` feeds `tick` only the set `tools/loop/poll.sh` reports as moved, and `tools/loop/core/Tick.java:175-187` only reorders the existing queue — it never adds an item to it; `tools/loop/state.sh:561-596` (`cmd_queue`) replaces `.queue` onl

- **The split** ⊨: the run's verdict `too-wide` — the continuation was ended at the context bound of 200000 tokens (LOOP_ITEM_CONTEXT_MAX) at 201144 tokens, with two sessions spent reading and 0 tracked changes landed — was reshaped into three children under #1426, one per requirement the change declares:
  - #1471 — the item boundary re-runs the pre-screen and replaces the queue (task 1.1, 2.1; guard `run#anItemAnsweredMidRunIsWorkedByTheSameRun`, cause `tools/loop/run.sh:1031`).
  - #1472 — a boundary whose reading cannot be taken keeps its queue and records the failure (task 1.4; guard `run#aBoundaryWithoutAReadingKeepsItsQueue`, cause `tools/loop/run.sh:1038`).
  - #1473 — the record names the boundary an item was offered at, and a boundary does not re-plan an item in flight (tasks 1.3, 1.5, docs and evidence 4.1–4.3; guard `run#aBoundaryDoesNotReplanAnItemInFlight`, cause `tools/loop/state.sh:597`).

- **This item** now carries the tracker half's record and no work of its own; the OpenSpec change is `openspec/changes/the-item-boundary-re-runs-the-pre-screen/` (the requests half is #1462).

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1461 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/the-item-boundary-re-runs-the-pre-screen`.
