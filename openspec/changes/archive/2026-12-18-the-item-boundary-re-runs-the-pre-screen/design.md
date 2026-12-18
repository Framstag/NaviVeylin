# Design — the item boundary re-runs the pre-screen and replaces the queue

## Root cause

The run's queue is written once, by the pre-screen at the start. The item loop's only further pass is gated on an empty
queue and a one-shot counter (`tools/loop/run.sh:1031-1040` on base `7c0e540683da`), `tools/loop/poll.sh` reports only
the items whose state moved so `tick` can reorder the queue it already has, and `tools/loop/state.sh:561` (`cmd_queue`)
is the only writer that replaces `.queue`. An item answered, filed or unblocked while the run is going is therefore
never offered to that run.

## The single fix

At the end of each item, after its outcome is recorded and before the next tick, the run calls the pre-screen through
`prescreen-arm.sh`'s `pre_screen` (`tools/loop/prescreen-arm.sh:25`). `prescreen.sh` writes the new reading through
`state.sh queue`, which replaces `.queue`; the writer drops every issue already in `.items[]`, so the item that just
ended is never offered again. The old empty-queue pass and its `queue_passes` counter are removed, because the
boundary now re-reads every time. The deadline/bound-cut guard the old pass carried (issue #785) is kept at the
boundary, and the pass is skipped when the remaining time is less than the pre-screen's recorded per-boundary cost.

The cost is recorded beside `LOOP_ITEM_FLOOR_MINUTES` in `tools/loop/loop.conf`: **1m45s (105 s)**, measured on the run
of 2026-12-16, which is 1.5 % of the 65-minute floor an item is owed. The boundary reading runs before the floor rule
picks the next item, so the time it spends is part of the remaining time that rule reads.

## Blast radius

`tools/loop/run.sh` (one call site, one removed pass), `tools/loop/loop.conf` (one recorded cost), the guard case and
its declarations (`tools/loop/tests/cases/run-9.sh`, `tools/loop/tests/loop-case-index.sh`,
`tools/loop/tests/loop-mutations.sh`, `tools/loop/layout.tsv`), one guideline paragraph and one spec delta. No compiled
file, no device path: every assertion is a shell case on the real loop scripts.

## Alternatives eliminated

- **Re-read only when the run would stop** (the empty-queue pass). It misses the ordinary case: a queue that still holds
  another item never re-reads, which is how an answered decision waited for the next run while the queue was full.
- **Let the poll add the answered item to the queue.** `poll.sh` reports only which items moved, and the tick core
  reorders the existing queue rather than extending it; the pre-screen is the queue's only writer and the reading
  that decides eligibility.
- **Re-read inside an item.** The boundary is between items: a change to an item already running is read at its next
  start and never re-plans work in flight (the sibling requirement).

## Rollback

`git revert` of the landing commit: the boundary call, the removed empty-queue pass, the recorded cost, the guard
case and its declarations, the bounds, the guideline paragraph and the spec delta go back together.

## Open decisions

none
