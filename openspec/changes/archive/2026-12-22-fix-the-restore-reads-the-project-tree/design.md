# Design — the restore reads the project tree, not the patch

## Root cause

`restore_project_difference` (`tools/loop/leftovers.sh:577`) chose the paths to remove from the round's kept patch
when a patch existed (the removed `if [ -f "$patch" ]` branch). The kept patch is the worktree's diff against the
base; a path only the patch names was therefore treated as a write in the project tree and deleted there (measured
twice on 2026-12-18, removing `openspec/changes/*/` in the project tree).

## The single fix

The candidate paths come from the two project-tree readings only: the `before` and `after` `project_state` output is
concatenated, empty lines and `work-tree=` headers are dropped, and `loop_drop_ignorable_writes` filters it before
the status prefix and rename arrow are stripped (`tools/loop/leftovers.sh:583-584`). The kept patch is still the
round's record beside the item, but it never decides what is removed. A path only the patch names is left where it
stands.

## Blast radius

One production file (`tools/loop/leftovers.sh`), shared-name declarations (`tools/loop/shared.tsv`), the existing
case `run#childWriteOutsideTheWorktreeIsNoted` (`tools/loop/tests/cases/run-3.sh`) realigned to the new rule, one new
case and its row (`tools/loop/tests/cases/run-9.sh`, `tools/loop/tests/loop-case-index.sh`), mutation `1495.1`
(`tools/loop/tests/loop-mutations.sh`), the restated bounds in `tools/loop/layout.tsv`, one paragraph in
`guidelines/Backlog.recipes.md` section 7a and one requirement/scenario in
`openspec/specs/agent-issue-loop/spec.md`. No compiled file changes; the shell suite and structural checks stand in
for the build gate.

## Alternatives eliminated

- **Keeping the patch as a fallback when the two readings agree** was eliminated by the incident evidence: the
  project tree's readings are the only evidence of a write in the project tree, and an ignored path is in neither
  reading while still appearing in the worktree's patch.
- **Filtering patch paths through the project status** was eliminated because the case that must fail is a path that
  exists only in the patch; filtering it would leave the same patch-driven branch deciding what is removed.

## Rollback

Revert the `tools/loop/leftovers.sh` hunk to the previous `if [ -f "$patch" ]` branch and restore the `project_state_diff`
and `loop_drop_ignorable_writes` declarations in `tools/loop/shared.tsv`; the new case goes red again.
