# A bound ends an item as a cut whose successor continues on its branch

## Why

A bound costs the item a fresh base cut *and* the route its predecessor took. Measured 2026-12-27, second slot:
four of the twelve cycles ending 07:00 ended at the item bound — `#1491`, `#1494`, `#1507`, `#1534` (`item #N:
cut (the worker process exited 124 — the child exceeded 7200 s — the run ended it and everything it started)`),
1 200–1 700 s each, and `#1534` ended in the tail phase.

The engine already keeps that work: `commit-interrupted` writes the tree the clock ended to the item's branch
under a `Loop-Interrupted:` commit, `branch-state` reads that shape as `interrupted`, and the pre-screen counts it
as work. What is missing is the class the cut carries and the successor's decision: `start-item` renames the
branch aside (`loop/leftover/issue-<N>-…`, its commits kept) and cuts a fresh branch from the base, and the kept
patch is applied to *that*. The files return; the reasoning does not, and the bound is paid a second time.

## What changes

- A fifth cut class, `resumable`, beside `bound`, `child-failed`, `uncommitted` and `unverified`. It is written
  when the bound ends the item's own child and the item's branch reads `interrupted` at that moment. The result
  stays `cut`; only the successor changes.
- `worktree-arm.sh` asks `branch-state` for the item's branch and hands `start-item` the attempt when the answer is
  `interrupted`, so the branch is not renamed aside and the tree is the branch's head. `start-item` itself still
  infers nothing: a start handed no attempt keeps setting such a branch aside.
- The start's own line is printed for that attempt, so a run that resumes its predecessor's work says so.

## Impact

`tools/loop/run.sh` (the class), `tools/loop/state-item.sh` (the vocabulary), `tools/loop/worktree.sh` (the
continue arm), `tools/loop/worktree-arm.sh` (the read and the printed line), one case and four mutation records.
`LOOP_ITEM_GATE_SECONDS` and `LOOP_CHILD_MAX_SECONDS` are unchanged: the bound stays, and the work survives it.
