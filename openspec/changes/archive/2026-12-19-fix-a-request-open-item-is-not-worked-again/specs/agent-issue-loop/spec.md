# agent-issue-loop — deltas

## ADDED Requirements

### Requirement: A waiting change request is recorded and not worked again

The run SHALL record an item whose change request is waiting on a required check as `landed: request-open` with the
request's number, SHALL leave the item's in-progress mark and its branch in place instead of writing a closure, and
SHALL offer that request to the pre-screen at the next boundary with the verdict `request-open` rather than queueing
the item for a child again.

#### Scenario: A waiting request keeps its in-progress mark and its request number

- **WHEN** the close arm reads a required check still running and records `landed: request-open` for an item
- **THEN** the closure is skipped, the item keeps its in-progress mark and its branch, and the record carries the
  request's number
- **Case**: `land#aRequestOpenItemIsNotWorkedAgain`

#### Scenario: The pre-screen offers the waiting request instead of the item

- **WHEN** the pre-screen reads an item whose record carries `landed: request-open` with the request's number
- **THEN** it gives the item the verdict `request-open` with the request's number in the exclusion, does not queue the
  item again, and still offers another eligible item to a child
- **Case**: `land#aRequestOpenItemIsNotWorkedAgain`
