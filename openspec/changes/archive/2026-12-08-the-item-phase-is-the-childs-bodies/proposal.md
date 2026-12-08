# The round before the gate and the child it feeds are the item phase's arms

- LOOP-ROUTE: guidelines/Backlog.md §7a

## Why

The `item` phase is one row in `tools/loop/phases.tsv` (order 4–6) and two files: `tools/loop/child.sh` holds the
worker, the continuation and the empty-answer arms, and the entry holds the rest. Two arms of that phase were still the
entry's own bodies — the round that reads the diff before the gate (issue #758) and the gate child it hands its
findings to (issue #1230). Together they were 238 lines of `tools/loop/run.sh`, between the change child and the tail.

That is the cost the phase split exists to remove: an item that touches how a refusal is answered before the gate read
the **whole entry** (3 497 lines at this base) to change a line, and `--group run`'s children carry that read on every
turn. Measured on 2026-12-07: a hand landing of this shape is one hunk, one case, one mutation record and one `run`
group; the same work through the loop's own rounds was three cut attempts on the neighbouring unit (#1233).

- **root cause** — `tools/loop/run.sh:1238-1475` (this base) performs two phases whose owner row is `child.sh`, so the
  entry holds what the table says another file owns; `driver#anOwnedFunctionIsInItsOwnersFile` cannot see it, because
  an arm that is inline is not a function at all.
- **what lands** — `pre_gate_round` and `corrective_round` are `child.sh`'s bodies; the entry enters each through one
  call and reports the phase it performs. `pre_gate_ready` is the one value that crosses back: it says the round read a
  diff and nothing refused it, so the corrective round is the next thing the run does.
- **red case** — `run#thePreGateRoundAndTheCorrectiveRoundAreTheChildsOwnBodies`, which fails on this base under
  mutation `1229.1` (the entry's call replaced by `:`) and `1230.1` (the arm renamed in the file its row names).

## What the tables had to say, and why it is not bookkeeping

Three declarations moved with the arms, and each one is a fact a reader would otherwise have to rediscover:

- `phases.tsv` loses the row for the "change child stopped at the diff" site, because the entry no longer prints it —
  the phase is `child.sh`'s now and the table is one row per line the **entry** prints. The rows below it renumber.
- `layout.tsv` gives `child.sh` the `commit` and `note` kinds it now emits, and the new bounds of both files.
- `shared.tsv` is regenerated from the engine's own derivation (`layout_shared_awk` — the function the case compares
  against), because nineteen names now cross the two files and a hand-written row for each is a claim nobody checks.
  Five mutation records that anchored on those lines are re-pointed to `child.sh` with the indentation they now have.

