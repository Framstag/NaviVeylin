# Design

## The root cause, in one mechanism

`outside_write_patch_of` is called from `run_child` only where `project_state_differs "$before" "$after"` holds
(`tools/loop/child.sh:678`), and that predicate is a comparison of two `git status --porcelain -uall` readings
(`tools/loop/evidence.sh:252`). `git status` names no ignored path, so a child's write under
`openspec/changes/<change>/` — ignored by `.gitignore:82`, named by the profile as `LOOP_UNTRACKED_RECORD_DIR`
(`tools/loop/loop.conf:698`) — reaches neither the condition nor the writer's own untracked walk
(`tools/loop/leftovers.sh:266-272`, `--others --exclude-standard`). The work is left in the caller's tree and
recorded nowhere: no `LOOP-OUTSIDE-WRITE` line, no patch, no note.

## The single fix

Two edits, one mechanism each, both of them the pair #1092 wrote:

- `tools/loop/leftovers.sh:274-305` — the walk `keep_leftovers` already takes of the worktree
  (`tools/loop/leftovers.sh:215-232`) is taken of the caller's tree: `ls-files --others --ignored
  --exclude-standard -- "$record_dir"`, each path copied as a `/dev/null → b/<path>` hunk under the same
  262 144-byte bound, each larger one named, every other ignored path named in the patch's header at the same bound
  of forty. The header is written only into a patch that already carries something, so a phase that left nothing
  keeps no patch and no header.
- `tools/loop/child.sh:678-682` — the call moves above the condition, because the write this item is about is
  precisely the one the condition cannot see. The function is silent when there is nothing to carry, and the line,
  the note and the transcript's own sentence still speak only of a difference the comparison saw.

## Why the other two shapes were eliminated

- **`--ignored` added to the comparison's own reading** (`tools/loop/evidence.sh:252`) — eliminated: that reading
  is not a patch taker but a decider. Every ignored path in the project would become a difference, which is the
  state `LOOP_WRITE_IGNORE` (`tools/loop/lib.sh:1228`) and the requirement at
  `openspec/specs/agent-issue-loop/spec.md:485-487` exist to prevent: an editor's temporary would name a write and
  a strict run would refuse an item over a build directory. The item bounds this: capture decides nothing.
- **A second writer beside `outside_write_patch_of`** — eliminated: the file already owns patch writing, its walk is
  the one that answers this question for the worktree, and a second writer would be two readings of one tree with
  two bounds to keep in step.

## Blast radius

The patch taken for every plain phase now also walks the ignored record directory. On a tree whose record directory
holds an unarchived change, that patch carries those files — which are ignored, and which the round before it wrote
nothing of. They are named and carried rather than decided, and the phase is still silent when nothing was left; the
cost is one `git ls-files` walk per phase, the one `keep_leftovers` already pays per item.

Not changed: the comparison, `outside_write_line`, `LOOP_WRITE_IGNORE`, the item's verdict, the restore path
(#1098) and the kept worktree's own patch.

## Rollback

Revert the two hunks (`tools/loop/leftovers.sh:274-305`, `tools/loop/child.sh:678-682`) and the case's two arms:
the tree returns to #1092's shape, where an ignored write outside the worktree is recorded nowhere but nothing else
moves. Nothing persisted depends on the new bytes — the patch is a file beside an item, and a tree that already
carries one keeps it.
