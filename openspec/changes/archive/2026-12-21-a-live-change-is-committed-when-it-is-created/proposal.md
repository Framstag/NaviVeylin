# A live change is committed with the item that planned it

LOOP-ROUTE: guidelines/Backlog.md §6

## Why

A prepared change lived only in the project tree: `.gitignore` ignored the whole live change family, so the copy
`copy_named_change` wrote into the item's worktree (`tools/loop/worktree.sh:257`) stayed invisible to `end-item`'s
`git add -A` (`tools/loop/worktree.sh:560`) and reached no commit, and the source copy stayed behind in the project
tree after the item had consumed it.

- **Root cause** ⊨: the ignored change family hid the copied change from the first commit, while
  `copy_named_change` wrote no `x-issue:` into the copied `.openspec.yaml` and `loop_is_ignorable_write`
  (`tools/loop/lib.sh:1396`) had no branch for the change family, so once the ignore went the untracked source copies
  would refuse the project tree.
- **Fix** ➜: `.gitignore` no longer ignores `openspec/changes/*/`; `copy_named_change` writes `x-issue: <N>` when the
  field is absent (`tools/loop/worktree.sh:282`); `loop_is_ignorable_write` treats the change family as no child's
  write; and `end-item` removes the project-tree source copy after the first commit carries the change, naming the
  deletion in the run's record (`tools/loop/worktree.sh:585`).
- **Case** ⊨: `run#aCreatedChangeIsCommittedWithTheItem` — red before (`tests="1" failures="1"`, retained in
  `evidence/red-on-HEAD.xml`), green after (`tests="1" failures="0"`, retained in `evidence/after-change.xml`).
- **Guideline** ⊨: `guidelines/Backlog.md` section 6 ("Three facts about a tier-B change").

## What changes

surface: the changed paths — `git diff --name-only b1e65e6cc728968cdcbe3c4272b59871ba84dc58 -- . ':!openspec/changes/archive'`
