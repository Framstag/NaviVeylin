# Spec Delta

## ADDED Requirements

### Requirement: A suite prices the set it is asked for from what its cases last cost

Every run SHALL record the elapsed figure it already measures for each case, keyed by the case id and the digest of
the files that case's declaration names, so a figure is reused only while that case's own inputs are unchanged. A
selection whose cases all carry a figure SHALL be priced before its first case starts, printing the projection, the
case count, the pool it assumes and the ceiling it read. A selection no figure covers SHALL run and say that it is
unpriced.

#### Scenario: A measured run prices the next selection

- **WHEN** a run of a selection ends and an identical selection follows while every case's declared files are unchanged
- **THEN** the second run prints the projection before its first case's process group exists, with the case count and
  the pool it assumes
- **Case**: `driver#theSetIsPricedBeforeItRuns`

#### Scenario: A case whose inputs moved is not priced from its old figure

- **WHEN** the files a case's declaration names change, so the case's digest moves
- **THEN** the figure recorded under the old digest is not used for it, and the selection names that case as the one it
  cannot price
- **Case**: `driver#aCaseWhoseInputsMovedIsUnpriced`

#### Scenario: The projection is stated at the pool the run will use

- **WHEN** the same selection is projected at a pool other than the one the figures were measured at
- **THEN** the projection is the wall that pool implies and not the sum of the figures, and the line names the pool it
  was computed for
- **Case**: `driver#theProjectionIsThePoolNotTheSum`

### Requirement: A selection that cannot fit the ceiling is refused before it is paid

The suite SHALL bound the wall a selection may cost — `LOOP_SELFTEST_SET_MAX_SECONDS`, default the gate's step bound
— and a selection whose projection exceeds it SHALL exit 2 before any case's process group exists, naming the bound,
the projection, the pool it assumed, the dearest cases and the same selection at the host's CPU count. A caller that
raises its ceiling above the projection SHALL get its run, with that ceiling on the line. An unpriceable selection
SHALL NOT be refused for that.

#### Scenario: A set over its bound runs nothing

- **WHEN** a selection's projection exceeds `LOOP_SELFTEST_SET_MAX_SECONDS`
- **THEN** the suite exits 2 naming the bound, the projection and the dearest cases, no case's process group is
  started, and no scratch tree of a case is created
- **Case**: `driver#aSetOverItsBoundRunsNothing`

#### Scenario: A ceiling that covers the set is recorded

- **WHEN** the caller names a ceiling above the projection
- **THEN** the selection runs, and the line records the ceiling it accepted and the projection it accepted it for
- **Case**: `driver#aCeilingThatCoversTheSetIsRecorded`

#### Scenario: The refusal names the pool as one of its causes

- **WHEN** a projection at the pool the caller named exceeds the bound although the same selection fits it at the
  host's CPU count
- **THEN** the refusal names both figures and the pool each was computed for, so the cost is read as the pool's and
  not as the set's
- **Case**: `driver#theRefusalNamesThePoolItAssumed`
