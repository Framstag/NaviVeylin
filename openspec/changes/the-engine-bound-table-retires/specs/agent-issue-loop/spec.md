# Spec Delta — agent-issue-loop

## ADDED Requirements

### Requirement: Engine file growth is measured by the sensors, not a bound table

The loop's per-file line bound in `tools/loop/layout.tsv` SHALL NOT be checked by the suite, and the table SHALL carry no bound or raise note. Growth of an engine file SHALL be reported by the declared `source-size` and `hotspot` sensors, which name the path and its measure.

#### Scenario: A grown engine file is not a suite failure

- **WHEN** an engine script grows past the length it had
- **THEN** the loop suite does not fail for that file's length
- **Case**: `driver#noEngineFileBoundIsChecked`

#### Scenario: The inventory still names every script

- **WHEN** `layout.tsv` is read without its bound column
- **THEN** it still names every engine script and the suite still refuses a script with no row
- **Case**: `driver#theInventoryStillNamesEveryScript`

#### Scenario: The sensor names the growth

- **WHEN** an engine file passes the `source-size` sensor bound
- **THEN** the sensor reports the path and its measure so a tracker item names the grown file
- **Case**: `hotspot#sourceSizeFilesTheGrownEngineFile`

#### Scenario: The retired bound leaves no stale record

- **WHEN** the bound check and its mutation record are removed
- **THEN** the mutation harness has no record targeting the retired case and reports none as stale
- **Case**: `driver#theRetiredBoundLeavesNoMutationRecord`
