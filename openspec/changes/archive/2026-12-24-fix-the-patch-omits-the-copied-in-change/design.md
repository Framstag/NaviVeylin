# Design — The leftover patch carries only what the item wrote

## Root cause

`keep_leftovers` (`tools/loop/leftovers.sh:229-270`) walks `git -C "$LOOP_WORKTREE" ls-files --others --exclude-standard`
and writes every untracked file into `<item dir>/leftover-from-killed-run.patch`. `copy_named_change`
(`tools/loop/worktree.sh:257-291`) copies the item's prepared change directory into the worktree before the worker
starts, leaving it untracked because the worktree is cut from the base. Nothing in `keep_leftovers` knows which path
the run itself copied in, so the copied change directory's files are recorded as the item's work.

## The single fix

- Read the item's copied-in change directory from the run state `.changeCopies[<item>].source`
  (`tools/loop/state-item.sh:44-66`), falling back to `<item dir>/change-copy.json` written by
  `tools/loop/worktree-arm.sh:281-283`, and validate it belongs to `LOOP_CHANGE_SOURCE_DIR`.
- In each of the three `keep_leftovers` enumerations (untracked paths, ignored paths under the record directory,
  other ignored paths), skip any path under that directory and increment a counter.
- Emit one header line in the patch naming that directory and the number of paths left out:
  `# left out <n> path(s) the item itself copied in: <dir>`.

The copied directory is the only path the item received ready-made; the item's own untracked work is still carried.

## Blast radius

`tools/loop/leftovers.sh`, the section 7b paragraph in `guidelines/Backlog.recipes.md`, one new requirement in
`openspec/specs/agent-issue-loop/spec.md` (delta in this change), one new case in
`tools/loop/tests/cases/run-9.sh` with its dispatch arm in `tools/loop/tests/loop-case-index.sh`, one mutation
record in `tools/loop/tests/loop-mutations.sh`, and the raised bounds in `tools/loop/layout.tsv`. No compiled file is
touched.

## Alternatives eliminated

- **Filter by `openspec/changes` family wholesale**: eliminated because an item that creates its own change must have
  its own change recorded in the patch; only the directory the run copied in is not the item's work.
- **Read only the patch's diff headers after writing**: eliminated because the patch must not carry the 208 copied
  files at all, and the header count needs the enumerated paths before they are written.
- **Exclude by size or ignore rule**: the copied-in change is neither oversized nor ignored; it is identified by the
  run's own copy record.

## Rollback

Revert the commit; `keep_leftovers` returns to copying every untracked path and the header line disappears.
