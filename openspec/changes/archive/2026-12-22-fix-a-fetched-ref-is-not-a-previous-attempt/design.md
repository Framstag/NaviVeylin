# Design — The rebase pass's fetched ref is not a previous attempt

## Root cause

`rebase_onto_base` calls `worktree.sh rebase-onto`, which fetches a standing request's branch from `origin` into
`refs/heads/<branch>` when the local ref is absent (`tools/loop/worktree.sh:1457-1460`). The pass recorded the
pre-rebase ref in `had_ref` (`tools/loop/leftovers.sh:702`) but never consulted it, and its `rebased` arm skipped the
drop, so the ref the fetch created stayed behind. The next `start-item` found `refs/heads/<branch>` and refused the item
as carrying a previous attempt's work (`tools/loop/worktree.sh:425-461`).

## The single fix

- `drop_fetched` returns immediately when `had_ref` is non-empty: a ref that stood before the pass is a branch the run
  itself started and is left exactly as today (`tools/loop/leftovers.sh:708`).
- `drop_fetched` now runs at the end of every arm (`tools/loop/leftovers.sh:756`), after a `rebased` arm has pushed its
  branch and after a `conflict` arm has aborted its rebase, so the ref the fetch created is removed from
  `refs/heads/`. It still refuses to drop a branch `origin` holds no copy of, so a local-only branch is never
  destroyed.

## Blast radius

`tools/loop/leftovers.sh` (`rebase_onto_base` / `drop_fetched`), `tools/loop/tests/cases/run-9.sh` (new case),
`tools/loop/tests/loop-case-index.sh` (the case's arm), `tools/loop/tests/loop-mutations.sh` (two mutation records),
and `guidelines/Backlog.recipes.md` section 7d (the rule). No compiled code is touched.

## Alternatives eliminated

- Relaxing `start-item`'s refusal for a branch that is only behind the base: rejected by the item — a branch a previous
  attempt left is the run's to leave alone, and the defect is the pass leaving one behind.
- Dropping every local branch the pass rebased, regardless of origin: rejected because it removes a branch the run
  itself started (the failure recorded at `prescreen#aBranchThatWasOnlyBehindTheBaseIsWorkedNotParked`).
- Keeping a fetched ref until a later boundary pass drops it: rejected because the boundary pass skips a branch that
  already carries the base (`tools/loop/leftovers.sh:784`), so no later pass drops it.

## Rollback

Revert the `rebase_onto_base` hunk and the case; the fetched ref stays behind after a boundary rebase and the next
start refuses the item again.
