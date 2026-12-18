## ADDED Requirements

### Requirement: A completed closure that names no commit is written unchecked, so the one landing gate is opt-in

A completed closure that names no commit is written unchecked, so the one landing gate is opt-in


#### Scenario: aCheckClosureAndACommentOnlyWriteNameTheirExemption

- **WHEN** the state the item names is present
- **THEN** the change this item names holds
- **Case**: `close#aCheckClosureAndACommentOnlyWriteNameTheirExemption`

#### Scenario: refusesACompletedClosureWithNoCommit

- **WHEN** the case is exercised
- **THEN** it answers as the item's record states
- **Case**: `close#refusesACompletedClosureWithNoCommit`

