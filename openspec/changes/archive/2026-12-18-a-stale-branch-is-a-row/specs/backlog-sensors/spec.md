## ADDED Requirements

### Requirement: A branch kept past its bound is a sensor row

The sensors report SHALL carry one row per branch the run keeps whose head is older than the registry's bound, SHALL
name the branch, the item its name carries and whether the tracker still holds that item open, and SHALL file one issue
per such branch. The sensor SHALL NOT delete or rewrite a branch.

#### Scenario: A kept branch past the bound is a row

- **WHEN** a branch the run keeps has a head older than the registry's bound
- **THEN** the report names the branch, its age and the item its name carries
- **AND** it files one issue for that branch
- **Case**: `sensors#aKeptBranchPastTheBoundIsARow`

#### Scenario: A branch whose patch the base carries closes its row

- **WHEN** the base now carries the branch's patch, or the branch is gone
- **THEN** the row closes without a person
- **AND** the closure names the reading that closed it
- **Case**: `sensors#aLandedBranchClosesItsRow`

#### Scenario: A branch naming no item is filed as unattributed

- **WHEN** a kept branch's name carries no item number
- **THEN** the row is filed naming that fact
- **AND** it is not skipped
- **Case**: `sensors#aBranchNamingNoItemIsFiledAsUnattributed`
