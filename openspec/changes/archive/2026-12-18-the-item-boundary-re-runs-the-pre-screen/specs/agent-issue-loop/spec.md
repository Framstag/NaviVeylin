## ADDED Requirements

### Requirement: The item boundary re-runs the pre-screen and replaces the queue

At every item boundary the run SHALL re-run the pre-screen through its pre-screen arm and SHALL replace the queue
with the new reading before the next item is picked, so an item whose decision is answered, a newly filed item or one
whose blocked-by edge clears while the run is going is offered to the same run.

#### Scenario: An item answered mid-run is worked by that run

- **WHEN** a decision is answered while a run is between items
- **THEN** the next boundary's pre-screen offers the item
- **AND** the run works it without waiting for the next run
- **Case**: `run#anItemAnsweredMidRunIsWorkedByTheSameRun`
