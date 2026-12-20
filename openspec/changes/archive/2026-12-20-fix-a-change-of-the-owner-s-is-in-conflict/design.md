# Design — a conflicting owner's request is rebased from the forge head and its declaration conflict resolved in the worktree

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Root cause

The boundary pass calls `rebase_onto_base`, which ran `worktree.sh rebase-onto` on the local branch ref and never
published the result. A standing request's branch may carry a local rewrite that never reached the remote (the
shape an earlier boundary's unpushed rebase leaves), so the rebase repaired a head nobody else reads and the forge
kept the request `CONFLICTING`. The declaration resolver the rebase uses wrote its merged content to `$f` relative
to the script's working directory rather than to `$worktree/$f`, so a conflict confined to `tools/loop/layout.tsv`
or the declaration files left the conflict markers on the branch and wrote the caller's project tree.

## The single fix

`worktree.sh rebase-onto` takes an optional `forge` source. With it, the remote branch head is fetched into
`refs/remotes/origin/<branch>` and becomes the branch's head before the rebase, so a local rewrite the remote never
received is not carried; without it (the item branch at request creation) the local branch remains the source. The
declaration resolver writes its merged content to `$worktree/$f`, inside the worktree and never into the caller's
tree.

`rebase_onto_base` passes the forge source for the boundary pass and, when the run publishes (`--push yes`),
publishes the rebased head through `push_branch`; the publish flag reaches the pre-screen through `LOOP_PUSH` from
`prescreen-arm.sh`, and a run asked for no push still pushes nothing.

## Blast radius

`tools/loop/worktree.sh`, `tools/loop/leftovers.sh`, `tools/loop/prescreen.sh`, `tools/loop/prescreen-arm.sh`;
one guideline paragraph (`guidelines/Backlog.recipes.md` section 7d); two requirements with two scenarios in the
change delta; the boundary case in `tools/loop/tests/cases/run-9.sh` rewritten and the declaration case added,
with its row in `tools/loop/tests/loop-case-index.sh`; mutation rows `1490.1`, `1490.2` and the updated `1497.1`
pattern in `tools/loop/tests/loop-mutations.sh`; five `layout.tsv` bound rows raised to the files' new sizes. No
compiled file, no state schema and no Kotlin source is edited.

## Rollback

Remove the `forge` source branch and publish call (`worktree.sh`, `leftovers.sh`), restore the resolver's `$f`
targets, drop the `LOOP_PUSH` hand-off (`prescreen.sh`, `prescreen-arm.sh`), revert the guideline paragraph, the
spec delta, the two cases, the mutation rows and the layout bounds.

## Alternatives eliminated

- **Closing the superseded `hand/` pull request on the forge.** Eliminated because the loop has no forge-close
  path and the item's recorded decision continues the work as a rework seeded by the branch rather than retiring
  it; the same defect would leave every future standing request conflicting after an unpushed boundary rebase.
- **Resetting the local branch unconditionally inside `rebase-onto`.** Eliminated because the same verb rebases an
  item's own branch at request creation, where the local commits are the work being published and the remote may
  hold an older head; only the boundary's standing-request call carries the forge source.
- **Pushing the boundary rebase regardless of `--push`.** Eliminated because a run started without the publish flag
  promises that no push happens (`worktree#noPushWithoutTheFlag`); the flag is handed into the pre-screen child
  instead.
