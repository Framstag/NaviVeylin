## ADDED Requirements

### Requirement: An adoption never advances the base past its remote or takes a cut child's commit

The run's adoption SHALL NOT replay a branch the base cannot fast-forward onto the base branch, and SHALL refuse a
branch whose commits carry a `Loop-Interrupted:` trailer. A refused adoption SHALL leave the base where it was and set
the branch aside under a leftover name.

#### Scenario: A divergent adoption is refused before writing

- **WHEN** an adoption meets a branch the base cannot fast-forward and the project tree has a difference the run is
  allowed to merge over
- **THEN** `adopt-item` exits 5 naming the replay it refuses, leaves the base commit and the working tree untouched,
  and leaves no conflict marker in the tree
- **Case**: `land#aReplayRefusalLeavesNoConflictMarkerBehind`

#### Scenario: The base stays at its remote's tracking ref after a refused replay

- **WHEN** `adopt-item` is handed a divergent branch whose base is level with `origin/<base>`
- **THEN** the adoption exits 5 naming the replay, writes none of the attempt's files, and
  `rev-list --count origin/<base>..<base>` stays 0
- **Case**: `land#aReplayThatWouldAdvanceTheBaseIsRefused`

#### Scenario: A cut child's commit is never adopted

- **WHEN** an adoption is handed a branch whose commit carries the `Loop-Interrupted:` trailer
- **THEN** it exits 5 naming the trailer, leaves the base where it was, and writes none of the committed files
- **Case**: `land#aWipCommitIsNeverAdopted`

### Requirement: A base ahead of its remote is a land action in the report

A run that refuses a base branch ahead of `origin/<base>` SHALL name the base publish in its report's action list as a
land action, with the branch and the command that publishes it.

#### Scenario: A base ahead of its remote is a land action in the report

- **WHEN** a run refuses a base branch ahead of `origin/<base>` and prints its report
- **THEN** the report counts one land action named for the base branch and prints `land <base> onto origin/<base>`
  with `git -C <root> push origin <base>`
- **Case**: `run#theBaseAheadOfItsRemoteIsRefused`
