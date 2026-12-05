## MODIFIED Requirements

### Requirement: The inbox is read by a consumer that proposes and never decides

The project SHALL provide a named consumer of the inbox that reads `tools/issues/shaping.sh` and, for every open item
it finds, proposes **at least two distinct mechanisms** the item could be reshaped into, plus a row that leaves the
item alone, each with a `file:line` verified in the tree and the cost of taking it. The proposal SHALL be an
enumerated, priced set: every row is read against one rubric — whether it removes the proven cause, what taking it
costs, what residue it leaves owed, and whether the tracker already holds it — and every row carries one integer
score, 0–10, in a block marked for parsing, with the outcome the number implies and the clause of the proposal it
rests on. The row that leaves the item alone SHALL be scored on the same scale, so a rejection has a baseline to be
read against. The duplicate column SHALL be the tracker's own answer rather than the session's memory: the consumer
SHALL read it from `tools/issues/duplicates.sh`'s fingerprint and `nvid` report, and SHALL name the item or the
`nvid` collision it found. The consumer SHALL write nothing until the owner chooses, and then SHALL write only
through the existing writers, so the shaping label leaves in the same write that records the new shape.

#### Scenario: The consumer proposes from the item's own statement

- **WHEN** the consumer runs and the inbox holds an item whose comment states a verdict and its clause
- **THEN** it proposes one mechanism or a set of children for that item, each proposal naming the `file:line` it read, and repeats the verdict and clause the queue printed rather than a summary of its own
- **Case**: `shaping#theConsumerProposesFromTheItemsOwnStatement`

#### Scenario: The proposal is an enumerated set with a row that leaves the item alone

- **WHEN** the consumer proposes for an item and the tree supports more than one mechanism
- **THEN** its proposal carries a marked table of at least two distinct mechanisms and one row that leaves the item alone, whose columns name the mechanism, the proven cause it removes, its cost, its residue and whether the tracker already holds it
- **Case**: `shaping#theConsumerEnumeratesItsShapes`

#### Scenario: Every shape in the set carries a score read off the rubric

- **WHEN** the consumer presents the set
- **THEN** each row carries one integer 0–10 in a marked score block, with the outcome it implies and the clause of the proposal it rests on, and the row that leaves the item alone is scored on the same scale
- **Case**: `shaping#everyShapeCarriesAScore`

#### Scenario: The duplicate column is the tracker's answer, not the session's memory

- **WHEN** a proposed row would file a child whose claim or number the tracker already holds
- **THEN** the row says so from `tools/issues/duplicates.sh`'s fingerprint report or the `nvid` marker, and the creator's duplicate refusal stays the backstop at filing time
- **Case**: `shaping#theDuplicateRowIsTheTrackersAnswer`

#### Scenario: Nothing is written before the owner chooses

- **WHEN** the consumer has proposed a reshape and no owner has chosen
- **THEN** no label, comment, state and no child item exists that the proposal alone did not ask for, and the item still carries the shaping label and its statement
- **Case**: `shaping#theConsumerWritesNothingBeforeTheOwnerChooses`

#### Scenario: The approved reshape leaves through the writers that already exist

- **WHEN** the owner chooses a proposal
- **THEN** each child is filed with `tools/issues/create.sh` — as a tier-A finding when it carries a cause, never shape-less — and the item's new shape is recorded by `tools/issues/update.sh`, whose write takes the shaping label off, so the queue no longer lists it
- **Case**: `shaping#theApprovedReshapeLeavesThroughTheExistingWriters`
