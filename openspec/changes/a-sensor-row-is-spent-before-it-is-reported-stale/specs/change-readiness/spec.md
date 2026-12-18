## ADDED Requirements

### Requirement: The sensor tick reports a row it could not measure: the report is ungated, and no selector can spend a row's first exerc

The sensor tick reports a row it could not measure: the report is ungated, and no selector can spend a row's first exercise


#### Scenario: unmeasuredSelectsTheRowsWithNoRecord

- **WHEN** the state the item names is present
- **THEN** the change this item names holds
- **Case**: `run#unmeasuredSelectsTheRowsWithNoRecord`

#### Scenario: theReportIsGatedOnTheRecord

- **WHEN** the case is exercised
- **THEN** it answers as the item's record states
- **Case**: `workflow#theReportIsGatedOnTheRecord`

