# Design — A live change is committed with the item that planned it

## Root cause

`.gitignore` ignored `openspec/changes/*/`, so the change directory `copy_named_change` copied into the item's
worktree was invisible to `end-item`'s `git add -A` and no commit carried it. The same family had no branch in
`loop_is_ignorable_write`, so removing the ignore alone would make the project-tree check refuse a tree for the
untracked source copy. The copied `.openspec.yaml` also carried no `x-issue:`, and the source copy in the project
tree was never removed after the item's commit.

## The single fix

- Remove the `openspec/changes/*/` ignore rule and its two-exception comment from `.gitignore`; the archive stays
  tracked without an exception.
- In `copy_named_change`, append `x-issue: <issue>` to the copied `.openspec.yaml` when the field is absent. The
  item's number is already known at creation time, and the hygiene check refuses an open change that names no issue.
- In `loop_is_ignorable_write`, treat the change family (`$family` and `$family/*`) as no child's write, so an
  untracked source copy in the project tree does not refuse the run's start or a landing.
- In `cmd_end_item`, after the first commit carries the change, remove the recorded source copy from the project
  tree and emit `change-source-removed` (declared in `tools/loop/events.tsv`) with the item and source path. The
  removal happens only when `HEAD` carries the directory and the run has a record path.

## Blast radius

`tools/loop/worktree.sh` (copy-in and end-item), `tools/loop/lib.sh` (ignorable-write filter), `tools/loop/events.tsv`
(new event kind), `.gitignore`, `tools/loop/run.sh` (stale comment), `tools/loop/loop.conf` (stale comment),
`guidelines/Backlog.md` (the tier-B change facts), the test fixture `tier_b_change` (it no longer appends the removed
ignore rule), and one new case with its mutation record. No compiled code is touched.

## Rollback

Revert the commit: the ignore rule returns, the copy-in stops writing `x-issue:`, the filter stops ignoring the
family, and `end-item` stops deleting the source copy. No data migration or schema change is involved.

## Alternatives eliminated

- **Keep the ignore and `git add -f` the change:** `git clean -fdx` still deletes a directory no branch carries, and
  the ignore keeps telling readers that a change is local work in progress.
- **Commit the change directly to `main`:** the base is only reached through the forge (issue #1350), so the change
  rides the item's branch and reaches `main` when the item lands.
- **Leave the source copy for the clean command:** the item's own commit is the first moment the branch carries the
  change, so the run removes its own copy then and names the deletion in its record; the clean command keeps
  reporting older consumed sources.

## Open decisions

none
