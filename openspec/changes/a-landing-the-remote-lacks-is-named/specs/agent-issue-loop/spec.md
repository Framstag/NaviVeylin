# agent-issue-loop — deltas

## ADDED Requirements

### Requirement: A landing the base's remote-tracking branch lacks is named unpublished

A landing whose recorded `merged.sha` the base's remote-tracking branch does not carry SHALL NOT be counted as a
landing; the report SHALL name it as unpublished with its item, branch and commit. A landing commit the remote's
base branch carries SHALL remain counted, and a closure whose record carries no `merged.sha` SHALL be left as a
record with no commit, with no unpublished figure and no failure.

#### Scenario: An unpublished landing is named

- **WHEN** an item's recorded landing commit is absent from the base's remote-tracking branch
- **THEN** the report's landings line names it as unpublished with its branch and commit, does not count it as a
  landing, and leaves a closure with no landing commit as a record with no commit
- **Case**: `land#anUnpublishedLandingIsNamed`

#### Scenario: A published landing is counted

- **WHEN** an item's recorded landing commit is carried by the base's remote-tracking branch
- **THEN** the report counts it as a landing and does not name it unpublished
- **Case**: `land#aPublishedLandingIsCounted`
