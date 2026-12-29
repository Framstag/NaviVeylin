# agent-issue-loop delta

## ADDED Requirements

### Requirement: A falsified answer names the difference the run recorded

The note an item records and the evidence its closure carries for a falsification over a tree still at the run's base
SHALL carry the same clause, with the same conditions: it names the difference the run recorded, it places that
difference on no child, it leaves the verdict and the closure as they stand, and an item whose record carries no
reading SHALL get none.

#### Scenario: A falsified answer names the paths the run recorded

- **WHEN** a child answers that the item's premise does not hold, leaves the item's tree at the run's base, and the
  run recorded paths changed in the project's own tree while that child ran, none of them placeable on the child
- **THEN** the item is still recorded and closed as `falsified` on the measurement it named, and the note the item
  records and the evidence its closure carries both name the paths the reading recorded, in the same conditional
  words the empty-tree arms use
- **Case**: `run#aFalsifiedAnswerNamesTheOutsideWrite`

#### Scenario: A falsification with no reading keeps its record

- **WHEN** a falsification is recorded over a tree at the base for a child that wrote nothing into the project's own
  tree
- **THEN** the note and the evidence are what the arm writes today, with no clause about the caller's tree
- **Case**: `run#falsifiedSkipClosesWithItsMeasurement`
