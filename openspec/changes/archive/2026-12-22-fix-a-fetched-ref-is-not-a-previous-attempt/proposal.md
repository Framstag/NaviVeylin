# The rebase pass's fetched ref is not a previous attempt

LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

A boundary pass that rebases a standing request whose branch lives only on the remote fetches that branch into
`refs/heads/<branch>` to check it out (`tools/loop/worktree.sh:1457-1460`). The pass left the ref behind after the
rebase and push, and the next start of that item read it as a previous attempt's work and refused the item.

- **Root cause** ⊨: `rebase_onto_base` recorded whether the ref existed before the call (`tools/loop/leftovers.sh:702`)
  but never consulted it: its `drop_fetched` skipped a ref the remote did not hold and its rebased arm skipped the drop
  entirely, so the ref the fetch created stayed in `refs/heads/`.
- **Fix** ➜: `drop_fetched` returns when the ref existed before the pass, and is called on every arm after the push or
  the conflict (`tools/loop/leftovers.sh:708`, `:756`), so only the ref the fetch created is removed and a branch the
  run itself started is untouched.
- **Case** ⊨: `run#theBranchTheRebaseFetchedIsNotAPreviousAttempt` — red before (`tests="1" failures="1"`, retained in
  `evidence/red-on-HEAD.xml`), green after (`tests="1" failures="0"`, retained in `evidence/after-change.xml`).
- **Guideline** ⊨: `guidelines/Backlog.recipes.md` section 7d ("A rebase invalidates the gate evidence it rewrites").

## What changes

surface: LOOK: 32 matches in 12 files for the case name — `tools/look.sh 'theBranchTheRebaseFetchedIsNotAPreviousAttempt' --files`; the changed paths — `git diff --name-only 2a708e9ab2a93cdeeef009e12949ec8b382c9ca2 -- . ':!openspec/changes/archive'`
