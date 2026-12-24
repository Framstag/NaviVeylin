# Design — The start's own change copy is not dirt

## Root cause

`cmd_start_item` reads `gitw status --porcelain` (`tools/loop/worktree.sh:410`) and refuses any output as "the
worktree is not clean". The named change `copy_named_change` (`tools/loop/worktree.sh:257`) copies into the worktree
stays untracked until the item's first commit, so a second start for the same item — the retry the run makes — sees
`?? openspec/` and refuses the tree the run itself made.

## The single fix

When `--change` is given, `cmd_start_item` computes the copied path `$LOOP_CHANGE_SOURCE_DIR/<change>` and reads
`git status --porcelain -uall`, dropping entries whose path is that directory or below it before the refusal test.
Every other uncommitted path is still dirt, and the refusal prints only those entries.

## Blast radius

`tools/loop/worktree.sh` (the dirty-tree guard in `cmd_start_item`), `tools/loop/tests/cases/run-9.sh` (the red and
green case `run#theItemsOwnChangeCopyIsNotDirt`), `tools/loop/tests/loop-case-index.sh` (its dispatch arm),
`tools/loop/tests/loop-mutations.sh` (record 1532.1), `tools/loop/layout.tsv` (the raised `worktree.sh` bound),
`guidelines/Backlog.recipes.md` (the rule in section 7d). Rollback is the same hunks reversed; no other path reads
the guard.

## Alternatives eliminated

- **Copy the change after the branch switch and the guard**: the copy is already there on a retry; the read would
  still see it from the previous start. The guard must know which paths the start owns.
- **Ignore `openspec/changes/` in `.gitignore`**: reverses issue #1455's owner decision that a live change is
  committed with its item.
- **Drop the dirty check**: would let an unfinished previous item's work be committed over; the check stays for
  every path beside the copy (asserted by the case's `wip.txt`).
