# Delta — the run's six counts have one spelling

## ADDED Requirements

### Requirement: The run's six counts have one spelling

The run's six counts — closed, adopted, mis-diagnosed, skipped, blocked and cut — SHALL be derived once, in the
core (`tools/loop/core/Report.java`), from the state's recorded `result` and `adopted` fields. `report.sh`, the
state's own report and its live `show` SHALL each print the counts the core answered rather than derive them
again, and the core SHALL answer the six counts as one JSON document.

#### Scenario: Every surface prints the core's six counts on a fixture run

- **WHEN** the report, the state's own report and the live `show` are read over a state holding one authored
  closure, one adopted closure, one falsified item, one skipped item, one blocked item and one cut item
- **THEN** the core answers `{"adopted":1,"blocked":1,"closed":2,"cut":1,"misdiagnosed":1,"skipped":1}`, and each
  surface prints `closed 2 · mis-diagnosed 1 · skipped 1 · blocked 1 · cut 1 · of which adopted 1` (the show
  prefixed by `progress `)
- **Case**: `report#theSixCountsHaveOneSpelling`
