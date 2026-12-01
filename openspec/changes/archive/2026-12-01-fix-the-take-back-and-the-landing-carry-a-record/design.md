# Design — two records for two arms the set does not name

## Root cause

None to fix in the engine: this item is the falsification, not a defect. Each arm the change records already exists
and is asserted by a case; what is missing is the record that proves the case notices the arm. The declaration is
the one place a falsification lives (`tools/loop/tests/loop-mutations.sh:5`, one mutation per invariant), and it
names 476 records — 28 for `tools/loop/child.sh`, 7 for `tools/loop/leftovers.sh` — of which none changes either
line this change quotes (`--only '1126.1 1126.2'` refuses with "the selection names no record").

## The single fix

Two records, each in the file's own shape `label@fifo@file@case@desc@exprs`:

- `1126.1`, placed beside `1125.1` (the same line, the other case):

  ```
  '1126.1@-@tools/loop/child.sh@run#childWriteOutsideTheWorktreeIsNoted@…@s|^    restore_project_difference "$2" "$before" "$after" "$outside_write_patch" \|\| true$|    : # the mutation leaves the difference standing|'
  ```

  The call is replaced by a no-op, exactly as `1125.1` does for `run#theRoundAfterAWriteStarts`. The two records are
  not duplicates: `1125.1`'s case fails on the run's **second item never starting** (`project-dirty`), this one's on
  the **tree and the transcript of the round that made the difference** — `run#childWriteOutsideTheWorktreeIsNoted`
  asserts `git status --porcelain` empty for the three paths and a `LOOP-OUTSIDE-WRITE-RESTORED:` line
  (`tools/loop/tests/cases/run.sh:3397-3400`), and neither follows from the other.

- `1126.2`, placed beside `1099.1` (the same file, the landing's own arm):

  ```
  '1126.2@-@tools/loop/leftovers.sh@run#mergesOverADifferenceItCannotPlace@…@s|^  landing_write_paths="\${landing_write_paths# \}"$|  landing_write_paths=""|'
  ```

  `landing_write_paths` is emptied where it is normalised, so `land_args` never carries `--outside-write-recorded`
  and the landing reads the live tree alone. Every path a round took back is gone from that tree by then, so the
  landing merges over nothing and prints no note — `run#mergesOverADifferenceItCannotPlace`
  (`tools/loop/tests/cases/run.sh:3481-3483`) fails on "the landing records the difference it merged over".

**Why the mutation is on the hand-over and not on the read.** `worktree.sh`'s `merge-item` is the landing's own
engine file and owns the `--outside-write-recorded` arm; emptying the hand-over in `leftovers.sh` is the smallest
edit that makes this case red without mutating a second file, and it is the arm this item's text names ("the recorded
difference emptied where the landing hands it over").

## Blast radius

Two lines added inside `MUTATIONS=()`, one comment block above each, and nothing else in the engine. The gate owes
`loop-mutations.sh --check` for a path under `tools/loop/**`, which reads the same file without mutating the tree;
the two records are then run once each by hand, red then restored green.

## Rollback

Delete the two records and their comment block. The harness's declared count returns to 476.

## Alternatives the evidence eliminated

- **A record on `worktree.sh`'s `--outside-write-recorded` arm instead of the hand-over.** Rejected: the item names
  `leftovers.sh`'s hand-over, and a second engine file would put the record's case and its mutation one indirection
  apart in a suite where every other record quotes the line the run executes.
- **A third record over `outside_write_line`** — already `12.3`'s arm, which fails the same case on the *recording*
  rather than on the take-back. A record that duplicates a covered arm proves nothing new.
- **No record for `1126.1` because `1125.1` mutates the same line.** Rejected: the two cases fail on different
  assertions and a record proves its own case notices; the line is shared, the invariant is not.

## No spec delta

The two requirements' text is unchanged — "A difference the run cannot attribute does not decide the item" already
states the take-back and the landing's reading of the item's record (`openspec/specs/agent-issue-loop/spec.md:499`),
and its cases already name both cases (`:500-501`). This delta adds the falsification those cases were missing, so
it changes no requirement and adds no scenario.
