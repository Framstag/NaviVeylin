## ADDED Requirements

### Requirement: Every live change lost its files in four seconds and nothing reported it: the set is ignored, so any tidy-up empties it

Every live change lost its files in four seconds and nothing reported it: the set is ignored, so any tidy-up empties it


#### Scenario: aHuskIsNamedAsAHusk

- **WHEN** the state the item names is present
- **THEN** the change this item names holds
- **Case**: `change-readiness#aHuskIsNamedAsAHusk`

#### Scenario: theWholeSetIsReadInOneCommand

- **WHEN** the case is exercised
- **THEN** it answers as the item's record states
- **Case**: `change-readiness#theWholeSetIsReadInOneCommand`

#### Scenario: aHuskIsOneIssue

- **WHEN** the case is exercised
- **THEN** it answers as the item's record states
- **Case**: `sensors#aHuskIsOneIssue`

