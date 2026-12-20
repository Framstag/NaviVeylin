## ADDED Requirements

### Requirement: A block whose class is a run fault is a cut

A block whose class is a fault of the run's own child — `child-failed`, `uncommitted` or `unverified` — SHALL end the
attempt as a `cut` carrying that class, and SHALL write no decision label, no comment and no queue entry, so the next
run starts the item again. The classes that name a finding about the item — `outside-write`, `refused`,
`unmergeable`, `child-blocked` — SHALL stay blocks, and a `cut` SHALL be refused beside one.

#### Scenario: A child that answered nothing ends the item as a cut

- **WHEN** a child exits short of its bound or answers nothing, and the run classifies the block `child-failed`
- **THEN** the item is recorded `cut` with that class, its branch carries the work, and no `agent/needs-decision`
  label, comment or queue entry is written for it
- **Case**: `run#aRunFaultBlockAsksNoQuestion`

#### Scenario: A cut names the run fault that ended it

- **WHEN** a `cut` records the class that ended it
- **THEN** the record carries that class and the report prints it as the cut's reason, and a class naming a finding
  about the item is refused beside a cut
- **Case**: `state#aCutNamesTheRunFaultThatEndedIt`

#### Scenario: A child's own claim the tree does not carry is a cut

- **WHEN** a report claims a commit the tree does not carry
- **THEN** the item ends `cut` with `uncommitted`, not a block
- **Case**: `run#childClaimWithoutCommitIsACut`

#### Scenario: A gate result the tally does not hold is a cut

- **WHEN** a report claims a gate result the tally does not hold
- **THEN** the item ends `cut` with `unverified`, not a block, and no decision label is written
- **Case**: `run#claimedGateWithoutEvidenceIsACut`
