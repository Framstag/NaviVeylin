## ADDED Requirements

### Requirement: The engine's commands are split by verb family, and the entry sources the chain it declares

The state's verbs SHALL live in five family files — the state's plumbing, the readers a report needs, the queue, the run's own, and one item's record — and `state.sh` SHALL be the entry that sources them. The layout SHALL declare each file with a bound, the functions it owns, and a position in the order, and the order's head SHALL be what the entry sources.

#### Scenario: anItemAnsweredMidRunIsWorkedByTheSameRun

- **WHEN** the case is exercised
- **THEN** the suite's structural rules hold over the split engine
- **Case**: `driver#everyEngineScriptIsInTheTable`

#### Scenario: theSourceOrderIsDeclared

- **WHEN** a script sources a block of the order, or an ordered row nobody sources
- **THEN** the order is read as the entry's chain with a second block, and a row no script sources is refused by name
- **Case**: `driver#theSourceOrderIsDeclared`

#### Scenario: aCallToALaterFilesFunctionFails

- **WHEN** a family file calls a function of a file it has not sourced yet
- **THEN** the call is refused with the line it stands on
- **Case**: `driver#aCallToALaterFilesFunctionFails`

#### Scenario: everyPrintOnlySiteIsConverted

- **WHEN** the print sites are read
- **THEN** they are the entry's chain, so the state's answers to a caller are not asked to be the run's events
- **Case**: `driver#everyPrintOnlySiteIsConverted`

#### Scenario: anOwnedFunctionIsInItsOwnersFile

- **WHEN** the layout's owner list is read against the files
- **THEN** every function is owned by the file that defines it
- **Case**: `driver#anOwnedFunctionIsInItsOwnersFile`

#### Scenario: theSharedNamesAreDeclared

- **WHEN** the names the split's files share are read
- **THEN** the declaration names each one, its assigner and its readers
- **Case**: `driver#theSharedNamesAreDeclared`
