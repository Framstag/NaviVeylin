# Spec Delta — agent-issue-loop

## ADDED Requirements

### Requirement: The suite records the phases each case's run reached

The loop's self-test SHALL give every case its own name and a trace path, and SHALL append one `<case>\t<phase>` row
for every `progress` boundary the case's own run reported in its run event file, deduplicated, without changing the
run's exit status. A trace table that is not there SHALL be read as "no trace" — no rows and no failure — rather than
as an empty set.

#### Scenario: A case's run reports a phase and the trace records it

- **WHEN** a case's run reports `progress gate` in the run event file and the trace table is written
- **THEN** the trace holds a `gate` row under the case's own name, a run that exits 2 still returns 2 after the write,
  and a missing trace table means no rows and no failure
- **Case**: `driver#thePhasesACaseReachedAreRecorded`
