# Design — a staged index is named at the start

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Root cause

`tools/loop/run.sh:699` reads the checkout's branch and refuses any branch other than the base or a detached HEAD;
it asks no question about the index. A staged difference against `HEAD` reaches the generic project-dirt block at
`tools/loop/run.sh:940`, whose patch is `git diff` (empty when the difference is staged only) and whose restore is
`git checkout -- <path>` (which takes the index, not `HEAD`), so a staged deletion is neither saved nor restored and
the run falls into the generic `project-dirty` refusal naming no count and no staged index.

## The single fix

Immediately after the branch guard in `tools/loop/run.sh`, read `git -C "$LOOP_ROOT" diff --cached --name-only`:
when it names at least one path, count the lines, take the first three, and refuse the start under the vocabulary
row `refuse-tree-with-staged-changes` (`tools/loop/events.tsv`) with `count` and `paths` fields, recording the
stop reason and exiting `LOOP_REFUSE` before the pre-screen. The run stages only inside its worktrees, so a staged
difference at the start is never the run's own and is not quarantined as ambiguous dirt.

## Alternatives the evidence eliminated

- **Normalising the index with `git restore --source=HEAD --staged --worktree .` at the start** was eliminated by
  the owed case `run#aStagedIndexThatDisagreesWithHEADIsNamedAtTheStart`: it requires the start to stop by name and
  print the count, and silently rewriting an operator's index would satisfy neither assertion.
- **Leaving the staged difference to the generic project-dirt block** is the defect: that block cannot save a
  staged-only difference (its patch is unstaged `git diff`) and cannot restore a staged deletion (`git checkout --
  <path>` reads the deleted index), so it produces the misleading "cannot tell its own leftover" refusal.

## Blast radius

One engine entry guard (`tools/loop/run.sh`, its `layout.tsv` bound raised with its reason), one event vocabulary
row (`tools/loop/events.tsv`), one case and its index arm (`tools/loop/tests/cases/run-10.sh`,
`tools/loop/tests/loop-case-index.sh`), one mutation record (`tools/loop/tests/loop-mutations.sh`), one guideline
paragraph (`guidelines/Backlog.recipes.md` section 7d) and the capability spec delta. Rollback is reverting the
commit.
