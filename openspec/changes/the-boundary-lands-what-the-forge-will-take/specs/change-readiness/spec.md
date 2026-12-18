## ADDED Requirements

### Requirement: The item boundary lands or records what the forge will take, so the ceiling counts only requests still in flight

The item boundary lands or records what the forge will take, so the ceiling counts only requests still in flight


#### Scenario: aBoundaryLandsWhatTheForgeWillTake

- **WHEN** the state the item names is present
- **THEN** the change this item names holds
- **Case**: `run#aBoundaryLandsWhatTheForgeWillTake`

#### Scenario: aConflictedRequestAtTheBoundaryIsNotCounted

- **WHEN** the case is exercised
- **THEN** it answers as the item's record states
- **Case**: `run#aConflictedRequestAtTheBoundaryIsNotCounted`

