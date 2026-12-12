# Design — the tick picks among ready items (#1172)

## Root cause

`cmd_next` answered one question — may this run start **another** item at all — and the *item* was whatever stood
first in `.queue` (`tools/loop/core/Budget.java:239`, `Json.get(objectOr(queue.get(0)), "issue")`). The run therefore
had no reading of "ready": the per-item record the run already writes (`.live[]`, `tools/loop/state.sh:567`) and the
forge's own count of work in flight were both available and both unread, so the queue's order was its only input and
`run#oneItemOrderIsFixed` could only assert the order among a run's processes.

## The single fix

One verb, one line of the item loop, two profile keys.

`tools/loop/core/Tick.java` answers the tick in the order it is stated:

1. **the bound on work in flight** — the open pull requests the caller counted against `--in-flight-max`; `0` is no
   bound, which is what a project that records none reads;
2. **readiness** — a queued item is ready when no `.live[]` row of it carries a `lock`;
3. **the item** — the first ready item in queue order.

`tools/loop/state.sh:418` (`tick`) asks the budget first and unchanged (`cmd_next_head`), then passes the two figures:
`LOOP_MAX_IN_FLIGHT` (`tools/loop/loop.conf:33`) and what `loop_open_prs` reads through `LOOP_OPEN_PRS_CMD`
(`tools/loop/loop.conf:37`, `loop_open_prs` at `tools/loop/state.sh:396`). A count that cannot be read is zero and a
note, never a stop: a check that cannot be made is not a refusal (the reading `cmd_next`'s quota check already takes).
`tools/loop/run.sh:979` asks `tick` where it asked `next`; `next` keeps its behaviour and its callers.

## What the red case now says

`run#oneItemOrderIsFixed` (`tools/loop/tests/cases/run-1.sh:632`) keeps its process-order assertions — a run still
starts exactly three processes for one item, in that order — and gains the statement the tick makes: with three
queued items and 21 started, `tick` answers 22 (the head is skipped, the rest of the order kept); with all three
started, `tick` exits 3 and says what the run waits for; with `--in-flight-max 2 --open-prs 2` it exits 3 and names
`LOOP_MAX_IN_FLIGHT`. On the base the case is red at the first `tick` call — the verb does not exist.

## Blast radius

`tools/loop/core/` (one new file, one dispatch arm, one usage line, and the two fields an ended run left unused in
`Budget.java`'s `Request` removed), `tools/loop/state.sh` (one new command, one extracted head, one helper),
`tools/loop/run.sh` (one line), `tools/loop/loop.conf` (two keys), `run-1.sh` (one case). Nothing reads `.live[]`
differently: the tick is its first reader, and a state written before `.live[]` existed has no rows, so every queued
item is ready.

## Rollback

Revert the diff: `next` is untouched, so restoring `tools/loop/run.sh:979` to `loop_state next` restores the old
scheduler without touching the core, the profile or the case.

## Alternatives the evidence eliminated

- **A parallel scheduler — per-item locks replacing the repository lock.** It needs one worktree path per run (the
  path `.pi/worktrees/loop` is fixed, `tools/loop/worktree.sh:5`), pays the measured 11-minute cold build per tree,
  and needs the landing queue the owner deferred (`guidelines/Backlog.why.md:59`). The recorded decision rejects it.
- **Counting only `.live[]`, without the forge.** An item's row ends when the run's step ends, while its pull request
  outlives the run — the count would read zero work in flight exactly when the forge holds most of it.
- **A hold instead of a stop when the bound is reached.** `next`'s vocabulary is continue/stop/hold, and a hold names
  a wait that clears itself (the provider's quota). The bound clears when a pull request lands, which is not a clock;
  a stop is the honest answer and the next run re-reads the count.
