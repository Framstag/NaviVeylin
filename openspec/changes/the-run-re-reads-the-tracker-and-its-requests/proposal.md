# The run re-reads the tracker and its requests

## Why

A run's queue is written **once**, by the pre-screen at its start, and its open requests are read per item and per
ceiling check. Between those readings the world moves, and the run cannot see it.

Measured on 2026-12-16, one operator working beside a live run: seventeen retried items and eleven answered decisions
landed on the tracker while the run was going, and **none of them reached that run** — its queue was fixed at 13:28, and
again at 05:37 after the restart. The four items it then worked it had already screened. Two runs stopped on
`LOOP_MAX_IN_FLIGHT` counting four requests that were `MERGEABLE` a second after the arm read them (#1419 fixed the
read itself; the *stale snapshot* is this item).

The operator's own model — decide the next step from what is open, what is answered and what is mergeable *now* — is a
run that re-reads at each boundary and acts on what the reading says.

## What changes

1. **The pre-screen is re-run at every item boundary**, not once per run: the queue is replaced by the new reading, and
   an item filed, answered or unblocked during the run is workable by it.
2. **The open requests are re-read at the same boundary**: a request now `MERGEABLE` is landed, a closed one is recorded,
   and a conflicted one is set aside rather than counted against the ceiling as though it might land.
3. **The run acts on what changed inside the same run** — an answered decision becomes a startable item, a landed
   request frees a slot, a withdrawn item leaves the queue.
4. **The record names the boundary it re-read at**, so an item's start says which reading offered it.
5. **A re-reading never re-plans an item in flight**: the boundary is between items, never inside one; a change to an
   item already started is read at its *next* boundary, and the item in flight is finished or cut by the rules it
   started under.

## Impact

- `tools/loop/run.sh` (the item loop's head: the pre-screen site moves into the boundary), `tools/loop/prescreen-arm.sh`
   (the arm a second pass calls), `tools/loop/state.sh` (the queue's replacement and the boundary record),
  `tools/loop/close-arm.sh` and `state.sh lock`'s ceiling read (live request state).
- `guidelines/Backlog.md` §7 and §5, `tools/loop/loop.conf` (the pre-screen's per-boundary cost and its bound).
- Cases: a re-screen at a boundary, an item answered mid-run worked by the same run, a request landed at a boundary
  freeing a slot, and a re-reading that does not re-plan an item in flight.

## surface

surface: one boundary's reading — `bash tools/loop/state.sh show` (the queue and the `live` rows) and
`bash tools/loop/prescreen.sh --json | jq '.queue | length'`
