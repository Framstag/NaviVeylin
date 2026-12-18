## ADDED Requirements

### Requirement: A standing request is never rebased: the branch goes conflicting after the next landing and the item stays out of the ru

A standing request is never rebased: the branch goes conflicting after the next landing and the item stays out of the run for good


#### Scenario: aConflictingStandingRequestIsRebasedAtTheBoundary

- **WHEN** the state the item names is present
- **THEN** the change this item names holds
- **Case**: `run#aConflictingStandingRequestIsRebasedAtTheBoundary`

#### Scenario: aRebaseThatConflictsLeavesTheBranchAsItStood

- **WHEN** the case is exercised
- **THEN** it answers as the item's record states
- **Case**: `run#aRebaseThatConflictsLeavesTheBranchAsItStood`

