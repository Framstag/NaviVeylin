# Design — a rebase marks the branch's gate evidence stale

LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Root cause

`tools/loop/worktree.sh:1314` (`cmd_rebase_onto`) rewrites the commits a gate read, but it neither records that the
branch's archived change evidence is now stale nor touches the two readers of that evidence. `carried_verification`
(`tools/loop/worktree.sh:603-615`) accepts any green XML or suite log under `openspec/changes/archive/<change>/evidence`
on the branch, and `carried_gate_red` (`tools/loop/worktree.sh:624-635`) reads a red `LOOP-GATE:` line from the same
directory, so `branch-state` and `adopt-item` read the old verdict after a rebase as if it measured the tree the base
now receives.

## The single fix

In `worktree.sh`:

1. `mark_rebased_evidence_stale` runs after a successful `rebase-onto`. It finds the archived changes the branch added
   relative to the base, and for each one with evidence files writes `evidence/gate-evidence-stale.md` naming every
   evidence file other than the stale record itself, then commits the record on the branch with the run's identity.
2. `carried_evidence_stale` checks for that record in the branch's archive, and both `carried_verification` and
   `carried_gate_red` return nothing when it is present. `branch_state_of` therefore reads `archived-not-green` for a
   stale green or red branch, and `adopt-item` refuses the branch rather than reading the old verdict.

CI on the new head validates the rebased branch (decision 2 of #1459), so the repair owes no second gate. The guideline
paragraph in `guidelines/Backlog.recipes.md` section 7d states the rule, and the new case
`run#aRebaseMarksTheGateEvidenceStale` covers both the green and the red evidence shapes.

## Blast radius and rollback

Touches `tools/loop/worktree.sh`, `guidelines/Backlog.recipes.md` section 7d, `tools/loop/tests/cases/run-9.sh`,
`tools/loop/tests/loop-case-index.sh`, `tools/loop/tests/loop-mutations.sh` and `tools/loop/layout.tsv`. No compiled
file, no state format and no tracker migration changes. Rollback is reverting those hunks.

## Alternatives eliminated

- **Delete the evidence directory on rebase.** It erases the red-on-HEAD and green proofs from the branch's history and
  still leaves `carried_gate_red`/`carried_verification` unable to name what was invalidated; the scenario requires the
  record to name the evidence.
- **Record the stale flag only in the run's machine-local state.** The branch is what a later run reads; a local flag is
  lost when the run ends and cannot stop adoption of the branch it rebased.
- **Guard only `carried_verification`.** A stale red branch would still read `gate-red` and a stale green branch's
  `carried_gate_red` would still scan the old log; the scenario requires the landing to read no old verdict.

## Open decisions

none
