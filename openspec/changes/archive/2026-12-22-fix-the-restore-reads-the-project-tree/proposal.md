# Proposal — the outside-write restore reads the project tree, not the patch

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7a

## Why

**Root cause.** `restore_project_difference` (`tools/loop/leftovers.sh:577`) took its candidate paths from the
round's kept patch whenever one existed (the removed `if [ -f "$patch" ]` branch). The kept patch is the worktree's
diff against the base and also names paths that were never written in the project tree, so a path only the patch
named was handed to the restore and `git checkout --` / `rm` removed it from the project tree.

**Evidence, verified against the tree (issue #1495).** The red case `run#theRestoreReadsTheProjectTreeNotThePatch`
fails on base `ffda8147963dff1017050773ac19aeab1ddc3cde` with the change absent: `the restore names back the project
reading's path alone, not the worktree patch's path: expected 'LOOP-OUTSIDE-WRITE-RESTORED: round-wrote.txt', got
'LOOP-OUTSIDE-WRITE-RESTORED: ops.txt'` — XML `tests="1" failures="1"` (`2026-12-22T16:37:21Z`),
`evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the requirement "The restore
names what it could not take back"; `guidelines/Backlog.recipes.md` section 7a "Running one item: the script, the
child and the package" carries the paragraph this change rewrites.

**Surface counted before the plan.** `tools/look.sh 'restore_project_difference'` reports 29 matches in 19 files
(one owner function, its caller, the case and mutation sites, the spec and guideline plus archived pointers and the
sibling change's docs); the delta adds one case in `tools/loop/tests/cases/run-9.sh`, one index row, one mutation
record, updates shared-name declarations and restates three layout bounds.

## What changes

- `tools/loop/leftovers.sh` — `restore_project_difference` derives its paths from the two `project_state` readings
  (`before` and `after`), through `loop_drop_ignorable_writes`, and ignores the kept patch for the decision; the
  patch remains the round's record.
- `tools/loop/shared.tsv` — `leftovers.sh` becomes a reader of `loop_drop_ignorable_writes`, and the
  `project_state_diff` row is removed because no other file reads it after the restore stops calling it.
- `tools/loop/tests/cases/run-9.sh`, `tools/loop/tests/loop-case-index.sh` — the new case
  `run#theRestoreReadsTheProjectTreeNotThePatch`.
- `tools/loop/tests/cases/run-3.sh` — realign `run#childWriteOutsideTheWorktreeIsNoted` to the rule that a
  patch-only path is left standing.
- `tools/loop/tests/loop-mutations.sh` — mutation `1495.1` restoring the patch-reading path list.
- `tools/loop/layout.tsv` — restated bounds for `run-3.sh`, `run-9.sh` and `loop-case-index.sh`.
- `openspec/specs/agent-issue-loop/spec.md` and `guidelines/Backlog.recipes.md` — the requirement and paragraph,
  plus a new scenario naming the case.
