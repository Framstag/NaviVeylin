# The tick picks among ready items — #1172

## Why

The run is a `while true` over one item and the item was the queue's head, unconditionally. Three facts the tree
already records went unread:

- `tools/loop/state.sh:567` writes one `.live[]` row per started item, carrying that item's `lock`; `state.sh:1259`
  drops the lock when the item ends — and no reader consults it.
- The run's one statement of what "next" means was `tools/loop/tests/cases/run-1.sh:632`,
  `run#oneItemOrderIsFixed`, which asserted a fixed order among a run's *processes* and said nothing about the order
  among the items the run may pick.
- The forge holds the count of work in flight, and `tools/sensors/conditions/pr-conflicts.sh:18` already reads the
  open pull requests; the loop did not.

The recorded decision on the item (`ITEM_DECISION`, recorded 2026-12-12) settles the fork the item left open: build
the **sequential tick** — `next` becomes a tick over the ready items in a stated order, consulting `.live[].lock`
and bounding work in flight with `LOOP_MAX_IN_FLIGHT` over the open pull requests — and keep the repository lock and
the one-gate-per-tree rule as they are.

## What changes

1. **`tools/loop/core/Tick.java`** (new verb `tick`): the three conditions in the order they are stated — the bound on
   work in flight, then readiness (a queued item is ready when no `.live[]` row of it carries a `lock`), then the item
   (the first ready item in queue order). One JSON document on stdout, like every other verb.
2. **`tools/loop/state.sh:418`** (`tick`): the budget's five conditions first and unchanged (`cmd_next_head`), then the
   tick's two figures — `LOOP_MAX_IN_FLIGHT` and the count `loop_open_prs` reads through `LOOP_OPEN_PRS_CMD`. A stop
   prints the core's sentence and exits 3, exactly as `next` did.
3. **`tools/loop/run.sh:979`**: the item loop asks `tick` instead of `next`. `next` stays, unchanged in behaviour, as
   the budget's own reading.
4. **`tools/loop/loop.conf:33`**: `LOOP_MAX_IN_FLIGHT` and `LOOP_OPEN_PRS_CMD`, so the bound is a recorded value of
   the profile and the forge is named there rather than in an engine file.
5. **`run#oneItemOrderIsFixed`** re-pointed (see `design.md`, "What the red case now says").

## Impact

LOOP-ROUTE: guidelines/Backlog.why.md §13

The engine (`tools/loop/**`), its core, its profile and one shell case. No Android, no native, no tracker vocabulary.
A project that records no bound (`LOOP_MAX_IN_FLIGHT=0`) gets today's behaviour: the head of the queue is next.
