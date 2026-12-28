## ADDED Requirements

### Requirement: The land queue names only a published branch whose item has not landed

The report SHALL name a branch as a landing only when the forge holds the branch and the base history does not
already carry a commit naming the item that owns it, so an unpublished wip branch and a branch an item's landed
fix superseded are not handed to a caller as work to land.

#### Scenario: A branch the forge does not hold is not a landing

- **WHEN** a run ends and its local repository holds a branch carrying a patch the base does not have that
  `origin` does not hold, beside a published branch that also carries an unlanded patch
- **THEN** the action list names the published branch as a landing and does not name the unpublished branch
- **Case**: `report#aBranchTheForgeDoesNotHoldIsNoAction`

#### Scenario: A branch whose item already landed on the base is not a landing

- **WHEN** a run ends and its local repository holds a published branch carrying unlanded work for an item whose
  base history already contains a commit naming that item (`(#N)`), beside a published branch for an item the
  base does not name
- **THEN** the action list names the second branch as a landing and does not name the superseded branch
- **Case**: `report#aLandedItemsBranchIsNoAction`
