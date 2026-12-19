## ADDED Requirements

### Requirement: A conflicting standing request is rebased at the boundary

The run SHALL list the owner's open pull requests at each item boundary, before the in-flight ceiling is read, and
SHALL offer every request the forge answers `CONFLICTING` to `rebase_onto_base`. The pass SHALL be idempotent per
boundary — a branch that already carries the base is not rebased again — and SHALL be skipped on a dry run. A branch
whose rebase conflicts SHALL be left as it stood and its conflicting paths recorded.

#### Scenario: A landing turns a request conflicting, and the next boundary repairs it

- **WHEN** a standing request reads `CONFLICTING` because an item's landing moved the base under its branch
- **THEN** the boundary records `pr-rebase … outcome=rebased` for that branch exactly once
- **AND** the branch is rebased onto the moved base before the tick reads the ceiling
- **Case**: `run#aConflictingStandingRequestIsRebasedAtTheBoundary`

#### Scenario: A rebase that conflicts leaves the branch as it stood

- **WHEN** `rebase_onto_base` returns `conflict` for a standing branch with the conflicting paths named
- **THEN** the record names those paths with `outcome=conflict`
- **AND** the branch is left exactly as it stood
- **Case**: `run#aRebaseMarksTheGateEvidenceStale`

### Requirement: The pre-screen asks the branch question only after the pass

The pre-screen SHALL offer the owner's conflicting standing requests to `rebase_onto_base` before it reads
`branch-state` for the owner's branch question, so a branch that was only behind the base is rebased and worked
rather than parked as a question. A dry run SHALL skip the pass and write nothing.

#### Scenario: A branch that was only behind the base is worked, not parked

- **WHEN** a branch differs from the base only because the base moved, and the boundary pass rebases it
- **THEN** the branch-state read answers a state the run may work
- **AND** the item is queued as work and no `agent/needs-decision` label is written
- **AND** a dry run leaves the branch unrebased
- **Case**: `prescreen#aBranchThatWasOnlyBehindTheBaseIsWorkedNotParked`
