# Design — the stall clock owes its case

LOOP-ROUTE: guidelines/Backlog.md §7b

## The root cause

The stall guard in `tools/loop/child.sh` compares two clocks inside the wait loop: the mtime of the child's own
stream, and the last time the worktree changed. A worker's poll writes the stream every ten minutes and the worktree
not at all, so the first clock never reached the bound and the guard could not see the poller. The base now reads both
(`child.sh:542-549`), but the comparison was never expressed as a reader — it was six lines inside a loop that runs
once a second — so the invariant had no case that could read it and no mutation that could take it away.

## The single fix

One reader, `child_stall_idle <now> <stream mtime> <last progress>`, which returns the seconds the child has produced
nothing: the larger of the two clocks. The guard calls it instead of comparing the clocks in place, and the case calls
the same reader — one function, read by the guard and by the proof, so the case cannot drift from the guard.

The reader is deliberately a *reader* and not a second clock: it takes the three numbers the guard already has and
answers one question. The guard's own decision (`idle >= stall_cap`) stays where it was, so the diff changes what is
testable and not what the run does.

## Blast radius

- `tools/loop/child.sh` — one function added (11 lines), the wait loop's six lines replaced by two. The values the guard
  reads are unchanged: `idle` was `max(now - mtime, now - progress_at)` and is that again.
- `tools/loop/tests/cases/child.sh` — one case and one row.
- `tools/loop/tests/loop-case-index.sh` — one arm.
- `tools/loop/tests/loop-mutations.sh` — one record.
- `tools/case-harnesses.json` — one group claimed.
- `tools/loop/layout.tsv` — two bounds restated, with their reasons.
- `tools/loop/events.tsv` — one word: `child_stall_idle` is declared a composer, so the engine's print-site rule admits
  the reader's one line (`driver#everyPrintOnlySiteIsConverted` refuses a function that hands back a value and no row
  admits it; issue #1844's rework round met that red at the gate and repaired it here).

Nothing outside `tools/loop/**` and `tools/case-harnesses.json` is touched, and no compiled file is in the diff, so the
gate is the loop's own suite (`tools/loop/tests/loop-selftest.sh`), offline.

## Rollback

Reverting the reader and the six lines it replaced restores the previous shape exactly: the guard compares the clocks
in place again and the case, the arm and the mutation go with it. The mutation `1844.1` is the inverse of the fix in one
line, so a reader who wants the old arithmetic can apply it and watch the case go red.

## The alternatives the evidence eliminated

- **Lowering the stall bound below 600 s** — the issue names it the wrong fix: a legitimate single call (a worker
  running its own Gradle suite) can take longer than a poll, and `tools/loop/prompts/worker.md:65-66` already forbids
  the poll in words.
- **A second clock on the item's event stream** — the stream is what the poll refreshes, so a clock read from it is the
  clock the poll defeats.
- **Reading the item's tool-result ledger** (`LOOP_TOOL_RESULT_AGE_TURNS`, `LOOP_REPEAT_READ`) — that ledger classifies
  a result the item already had; it does not know whether the child changed the tree, and it is the child's business
  rather than the guard's.
- **An end-to-end case that runs the whole run with a stub child** — it would prove the run's plumbing as well, but the
  stub has no shape for a child that keeps its own log alive without changing the tree, and the invariant the item
  names is the clock's, not the run's. The case reads the guard's own reader instead, and the mutation proves the
  reader is the one that decides.
