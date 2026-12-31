## ADDED Requirements

### Requirement: The run's own residue never reaches the item's commit

`end-item` and `commit-interrupted` SHALL move every untracked path the run's own children left in the item's tree into
the quarantine the start uses, before either staging path adds the whole tree, and SHALL name each path it moved. A path
SHALL be read as the run's residue by the rule the start already applies — a root dot-entry, or a name
`LOOP_PROJECT_RESIDUE_PATTERNS` carries, which SHALL name a root `evidence/` tree and `gate-run.log` — and when a path
lies inside a matching ancestor, that ancestor SHALL be what is moved. Nothing SHALL be discarded: the quarantine is a
move.

#### Scenario: The item's own work is committed and the residue beside it is not

- **WHEN** an item's worktree holds the item's own work beside a root dot-note, a file under a root `evidence/` tree and a
  root `gate-run.log`
- **THEN** `end-item` commits the item's work and none of the three reaches the item's branch
- **AND** each of the three is found under `<state dir>/quarantine/`, byte for byte

- **Case**: `worktree#endItemLeavesTheRunsOwnResidueOutOfItsCommits`

### Requirement: A deletion owes no census row

`tools/check-gate-coverage.sh` SHALL read the census of *present* tracked paths: a path the index holds while the tree
does not SHALL be counted as no member of the set the census measures, and SHALL NOT be printed
`LOOP-GATE-COVERAGE-UNNAMED`. Without it no change can remove a file, because the removal is staged only after the gate
has run.

#### Scenario: A tracked path the tree no longer holds is green

- **WHEN** a throwaway tree holds one tracked path that no glob of the profile names, and the file is deleted without a
  commit
- **THEN** the census exits 0, prints no `LOOP-GATE-COVERAGE-UNNAMED` line, and counts `tracked=0`

- **Case**: `gate#aPathNoGlobNamesIsRedNotGreen`

### Requirement: An allowlist row names a tree, never the repository root's residue

`tools/gate-coverage-allow.txt` SHALL carry no family row covering a root `evidence/` tree, no exact row for a root
scratch name, and no row for a root gate log: a row there is a decision that the gate does not measure that path, and the
run's own residue is removed rather than excused. The evidence a closure cites SHALL keep its family row under
`openspec/changes/*/evidence/*`.

#### Scenario: The allowlist and the tracked set carry no root residue shape

- **WHEN** the allowlist and `git ls-files` of the tree are read
- **THEN** neither carries a root `evidence/` family, a root dot-scratch name or a root gate log
- **AND** the census over the tracked set is green

- **Case**: `gate#theAllowlistHidesNoRootResidue`
