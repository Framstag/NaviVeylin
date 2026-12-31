# Spec Delta — agent-issue-loop

## ADDED Requirements

### Requirement: A mutation record names the symbol it mutates

A mutation record SHALL name the file and the symbol whose body it mutates and resolve its expression inside that symbol's span. A record SHALL NOT carry a line number, and a symbol the tree no longer defines SHALL fail the check naming the symbol and the case.

#### Scenario: A record applies after its file shifts

- **WHEN** lines are inserted above the symbol a record targets
- **THEN** the record still applies and mutates the same expression inside the symbol
- **Case**: `mutation#aRecordAppliesAfterItsFileShifts`

#### Scenario: A missing symbol is named

- **WHEN** the symbol a record names is removed or renamed
- **THEN** `--check` fails naming the symbol and the case, and the record is not silently skipped
- **Case**: `mutation#aMissingSymbolIsNamedAsStale`

#### Scenario: A non-unique expression is refused

- **WHEN** a record's expression matches more than once in the symbol's span
- **THEN** the harness refuses with `MUTATION-NOT-UNIQUE` naming the symbol and the matches
- **Case**: `mutation#aNonUniqueAnchorIsRefused`

#### Scenario: Every existing record names a symbol

- **WHEN** the migration completes over the record set
- **THEN** every record names a symbol, carries no line number, and applies to the file it names
- **Case**: `mutation#everyRecordNamesASymbol`
