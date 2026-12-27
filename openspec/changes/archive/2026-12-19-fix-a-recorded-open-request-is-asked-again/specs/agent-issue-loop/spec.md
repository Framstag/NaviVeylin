# agent-issue-loop — deltas

## ADDED Requirements

### Requirement: A recorded-open request is answered again until it lands or its passes run out

The run SHALL ask the forge again for every item whose record carries `landed.state == "request-open"`, record
the outcome as `pr-merged` (closing the item and releasing its branch) or `forge-merge-refused` with the reason,
and stop asking a request that is still pending after `LOOP_REQUEST_OPEN_MAX_PASSES` passes, naming it in the
report instead.

#### Scenario: A recorded-open request is asked again and its outcome recorded

- **WHEN** the run reaches a boundary or its end with an item whose record carries `landed: request-open` and a
  request number, and the forge now answers the merge
- **THEN** the arm asks the forge again, records `pr-merged` with the merge commit, closes the item and releases
  its branch
- **AND** a request whose forge answer is still the pending check increments its passes, and a refused ask records
  `forge-merge-refused` with the reason
- **Case**: `land#aRequestRecordedOpenIsAskedAgain`

#### Scenario: A request still pending after its passes is named rather than asked forever

- **WHEN** a recorded-open request is still pending after `LOOP_REQUEST_OPEN_MAX_PASSES` passes
- **THEN** the arm does not ask the forge for it again, and the report prints it with its request number and that
  it is not asked again
- **Case**: `land#aRequestRecordedOpenIsAskedAgain`
