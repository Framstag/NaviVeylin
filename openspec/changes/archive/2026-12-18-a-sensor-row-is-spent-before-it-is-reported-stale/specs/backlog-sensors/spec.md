## ADDED Requirements

### Requirement: The sensor tick's report is gated on the record and its unmeasured rows are selectable

The sensor pipeline SHALL run the report only when the commit's build record was read, so a tick whose commit has
no build artifact neither selects rows nor counts them as stale. It SHALL also run a dispatch-only step, gated on
the record, that selects every row with no measurement on record by `--unmeasured` whatever its cadence says, so
one dispatch spends the rows' first exercises.

#### Scenario: unmeasuredSelectsTheRowsWithNoRecord

- **WHEN** a dispatch selects the rows with no measurement on record by `--unmeasured`
- **THEN** every row with no measurement on record is selected whatever its cadence says, and a row that carries a
  measurement is not selected
- **Case**: `run#unmeasuredSelectsTheRowsWithNoRecord`

#### Scenario: theReportIsGatedOnTheRecord

- **WHEN** the pipeline's report step and its unmeasured-row dispatch step are read
- **THEN** both carry the record-ready gate, the report no longer runs when the record could not be read, and the
  dispatch runs only for a dispatch that asked to write
- **Case**: `workflow#theReportIsGatedOnTheRecord`
