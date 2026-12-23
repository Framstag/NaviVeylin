## ADDED Requirements

### Requirement: The run re-reads the tracker and its requests at every item boundary

The run SHALL re-run the pre-screen at every item boundary and SHALL re-read the open requests at the same boundary,
SHALL replace its queue with the new reading, and SHALL act on what the reading changed inside the same run. The
boundary SHALL NOT act on an item already in flight, and the record SHALL name the boundary an item was offered at.

#### Scenario: An item answered mid-run is worked by that run

- **WHEN** a decision is answered while a run is between items
- **THEN** the next boundary's pre-screen offers the item
- **AND** the run works it without waiting for the next run
- **Case**: `run#anItemAnsweredMidRunIsWorkedByTheSameRun`

#### Scenario: A request landed at a boundary frees a slot

- **WHEN** a request is mergeable or has been merged when the boundary re-reads it
- **THEN** the run lands it (or records the merge it already carries)
- **AND** the in-flight count drops before the next item starts
- **Case**: `run#aBoundaryLandsWhatTheForgeWillTake`

#### Scenario: A re-reading does not re-plan an item in flight

- **WHEN** an item's labels change while that item's child runs
- **THEN** the item finishes or is cut under the rules it started with
- **AND** the change is read at its next start
- **Case**: `run#aBoundaryDoesNotReplanAnItemInFlight`

#### Scenario: A boundary whose reading cannot be taken keeps its queue

- **WHEN** the pre-screen cannot answer at a boundary
- **THEN** the run keeps the queue it holds
- **AND** it records the reading it could not take rather than an empty queue
- **Case**: `run#aBoundaryWithoutAReadingKeepsItsQueue`
