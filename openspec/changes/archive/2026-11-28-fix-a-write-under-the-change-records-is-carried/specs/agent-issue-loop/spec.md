## MODIFIED Requirements

### Requirement: A difference left in the caller's tree is kept as a patch

When a phase of the run whose report file is a plain name ends, the run SHALL write what that phase left in the
caller's own tree to `<item_dir>/outside-write/<phase>.patch`, and SHALL name that file in the note it records for
the phase, so the tree has a record of what a round left in it without a second reading of a tree nobody vouched
for. The patch SHALL carry the tracked difference against `HEAD`, every path `git ls-files --others
--exclude-standard` names, and every path `git ls-files --others --ignored --exclude-standard` names under the
directory the profile names as the project's change records — which is the shape the kept worktree's own patch is
written in, taken of the caller's tree — and a path above the recorded size bound SHALL be named in the patch
rather than copied into it. Every other ignored path SHALL be named in the patch's own header at that same bound,
so a reader is told a path was there even where its contents are not carried. The patch SHALL be written whether
or not the comparison around the child reported a difference, because a write under an ignored path is exactly the
write that comparison cannot see; the file SHALL be written under the item's directory, which the run ignores in
the tree it records, so writing it SHALL NOT change that tree's status. The patch restores nothing, grades
nothing and decides nothing: an entry whose path no child of the run could have written is still not a write, the
comparison still leaves it out per `LOOP_WRITE_IGNORE`, and carrying a path is a record beside the phase and never
a replacement for it.

#### Scenario: A child's difference in the caller's tree is written down

- **WHEN** the project's own tree differs from its reading before a child when that child ends, and the run records the
  line naming the paths that changed
- **THEN** the difference is also written to `<item_dir>/outside-write/<phase>.patch`, the patch carries the tracked
  difference and each untracked path the tree's status names, `git apply --check` accepts it on the clean tree it was
  taken against, and the note the run records for the phase names that file
- **Case**: `run#childWriteOutsideTheWorktreeIsNoted`

#### Scenario: An ignored write under the change records is carried, not decided

- **WHEN** a child writes a path under the project's gitignored change records and the status reading taken around it
  reports no difference at all
- **THEN** the patch the phase keeps carries `+++ b/openspec/changes/<change>/<path>` while no line of the item records an outside write,
  so the work is kept beside the phase and the run's verdict about the item is what it would have been without it
- **Case**: `run#childWriteOutsideTheWorktreeIsNoted`
