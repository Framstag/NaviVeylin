# agent-issue-loop — deltas

## ADDED Requirements

### Requirement: A boundary whose pre-screen cannot answer keeps the queue it holds

When the pre-screen at the item boundary exits with a status other than the taken-reading answers (0 and the
nothing-eligible stop), the run SHALL record the failure and its exit status on `.run.prescreen`, SHALL leave
`.queue` as the run held it, and SHALL stop with a reason naming the pre-screen at the item boundary and its exit
status rather than ending on an empty queue.

#### Scenario: A boundary whose reading cannot be taken keeps its queue

- **WHEN** the mid-run pre-screen at the item boundary fails before it can read the tracker
- **THEN** the run records `.run.prescreen.failed` true with `.run.prescreen.status` set to the exit status, leaves
  the queue it held untouched, and its stop reason names the pre-screen at the item boundary and the exit status
  rather than an empty queue
- **Case**: `run#aBoundaryWithoutAReadingKeepsItsQueue`
