## ADDED Requirements

### Requirement: A request still reading CONFLICTING at the item boundary is recorded

At every item boundary the run SHALL read the open requests and SHALL record each request that still reads
`CONFLICTING` with its number, head branch, base and the `mergeable` reading, leaving a mergeable request
unrecorded as conflicted.

#### Scenario: A conflicted request at the boundary is recorded with its number and head

- **WHEN** an open request reads `CONFLICTING` when the run reaches the item boundary
- **THEN** the run records a `pr-conflicted` event naming its number, head branch and base, and leaves a request that
  reads `MERGEABLE` without such a record
- **Case**: `run#aConflictedRequestAtTheBoundaryIsRecorded`
