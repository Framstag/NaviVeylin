# The start's own change copy is not dirt

LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

After the ignore rule for the live change family went (issue #1455), the change copy `copy_named_change` places
in the item's worktree (`tools/loop/worktree.sh:257`) stands untracked. `start-item`'s dirty-tree guard reads the
whole worktree with `git status --porcelain` (`tools/loop/worktree.sh:410`) before it copies anything, so a retry of
the same item reads `?? openspec/` as dirt and refuses the tree the run itself made.

- **Root cause** ⊨: the dirty-tree guard in `cmd_start_item` (`tools/loop/worktree.sh:401`–`418`) treats every
  uncommitted path as dirt, including the change directory the item's own start copied into the worktree.
- **Fix** ➜: when `--change` is given, the guard reads `git status --porcelain -uall` and drops the entries whose
  path is under `$LOOP_CHANGE_SOURCE_DIR/<change>`, so the refusal names only the paths beside the copy
  (`tools/loop/worktree.sh:410`).
- **Case** ⊨: `run#theItemsOwnChangeCopyIsNotDirt` — red before (`tests="1" failures="1"`, retained in
  `evidence/red-on-HEAD.xml`), green after (`tests="1" failures="0"`, retained in `evidence/after-change.xml`).
- **Guideline** ⊨: `guidelines/Backlog.recipes.md` section 7d ("What it does with a start the worktree refuses").

## What changes

surface: 1 case added, 1 engine guard rewritten, 1 mutation record added, 1 guideline paragraph updated, 1 layout bound raised — `./tools/look.sh 'copy_named_change'` (10 matches in 6 files) and `./tools/look.sh 'worktree is not clean'` (57 matches in 30 files)
