## ADDED Requirements

### Requirement: An arm a case adds for the kept patch is falsified by a record

When a case adds an assertion that reads the kept patch of the caller's own tree — its content, or the tree it is
applied against — `tools/loop/tests/loop-mutations.sh` SHALL carry a record that names that case, mutates the line the
assertion reads and reddens the case on its own, and the set SHALL answer `--check` green over that record before the
red run is taken. The record's description SHALL name the arm it reddens.

#### Scenario: The kept patch's two arms each redden on their own record

- **WHEN** `tools/loop/tests/loop-mutations.sh --only 1141.1` removes the untracked-path walk that writes the patch's
  `+++ b/<path>` hunk, and `--only 1141.2` replaces the copy of `HEAD` the patch is checked against with a copy of the
  tree the run left
- **THEN** `run#childWriteOutsideTheWorktreeIsNoted` is red under each record on its own — at
  `tools/loop/tests/cases/run-3.sh:836` for `1141.1` and at `:842` for `1141.2` — the case is green again after the
  harness restores the line, and `--check` is green over both records before either red run
- **Case**: `tools/loop/tests/loop-mutations.sh` (`1141.1`, `1141.2`)
