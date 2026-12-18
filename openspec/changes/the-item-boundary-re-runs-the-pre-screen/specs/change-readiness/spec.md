## ADDED Requirements

### Requirement: The item boundary re-runs the pre-screen, so an item answered or filed mid-run waits for the next run

The item boundary re-runs the pre-screen, so an item answered or filed mid-run waits for the next run


#### Scenario: aBoundaryDoesNotReplanAnItemInFlight

- **WHEN** the state the item names is present
- **THEN** the change this item names holds
- **Case**: `run#aBoundaryDoesNotReplanAnItemInFlight`

#### Scenario: aBoundaryWithoutAReadingKeepsItsQueue

- **WHEN** the case is exercised
- **THEN** it answers as the item's record states
- **Case**: `run#aBoundaryWithoutAReadingKeepsItsQueue`

#### Scenario: anItemAnsweredMidRunIsWorkedByTheSameRun

- **WHEN** the case is exercised
- **THEN** it answers as the item's record states
- **Case**: `run#anItemAnsweredMidRunIsWorkedByTheSameRun`

