# Spec Delta — agent-issue-loop

## ADDED Requirements

### Requirement: A retirement carries its reason and its case

A guard retirement SHALL be recorded in one table with the date, the patron issue, the phrase it enforced, the file it stood in, why it went and the case that owned it. A row missing its issue, its phrase or its case SHALL fail the suite, and a retired phrase that reappears in the file the row names SHALL fail it too.

#### Scenario: A retirement writes one row

- **WHEN** a guard is retired
- **THEN** the table gains one row naming the issue, the phrase, the file it stood in, the case and the date
- **Case**: `census#aRetirementWritesOneRow`

#### Scenario: An incomplete row fails

- **WHEN** a row omits its issue, its phrase or its case
- **THEN** the suite fails and names the row and the absent column
- **Case**: `census#anIncompleteRowFails`

#### Scenario: A retired phrase that comes back fails

- **WHEN** the file a row names carries the phrase the row says was retired
- **THEN** the suite fails and names the row and the line, so a re-added rule cannot contradict its own record
- **Case**: `census#aRetiredPhraseThatComesBackFails`

### Requirement: A retirement removes or re-points the case in the same diff

A retirement SHALL remove the case that exercised the guard, or re-point it to the behaviour that remains, in the same change. A retirement that would need a case's assertions changed SHALL NOT be made: it is filed as a finding and the guard stays.

#### Scenario: A retirement names its case

- **WHEN** a guard that a case exercises is retired
- **THEN** the case is removed or re-pointed in the same change and the row says which
- **Case**: `census#aRetirementNamesItsCase`

#### Scenario: A retirement that would change an assertion is refused

- **WHEN** retiring a guard would require a case's assertion to change
- **THEN** no retirement is made, the guard stays, and a finding names the guard and the case
- **Case**: `census#aRetirementThatWouldChangeAnAssertionIsRefused`
