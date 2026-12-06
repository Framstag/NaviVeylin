## MODIFIED Requirements

### Requirement: The inbox is read by a consumer that proposes and never decides

The project SHALL provide a named consumer of the inbox that reads `tools/issues/shaping.sh` and, for every open
item it finds, proposes a **ranked set of shapes** — at least two distinct mechanisms the item could be answered by,
or where only one mechanism explains the symptom, that one mechanism,
plus the row that leaves the item as it stands — each naming the `file:line` it was read at and priced by the reader's
own rubric: the proven cause the shape removes, its cost, its residue, and whether the child it would file already
exists, that last one decided mechanically by the tracker's own tooling and never by reading. Every row SHALL carry
one integer 0–10 in the block the decision queue's sheets already carry, under the same four outcomes and their
brackets, checked by the reader those sheets are already checked by before the set is presented; the row the
consumer recommends SHALL hold the highest number, and the row that leaves the item as it stands SHALL be scored on
the same scale. It SHALL write nothing until the owner
chooses, and then SHALL write only through the existing writers, so the shaping label leaves in the same write that
records the new shape.

#### Scenario: The consumer proposes from the item's own statement

- **WHEN** the consumer runs and the inbox holds an item whose comment states a verdict and its clause
- **THEN** it proposes the set of rows for that item — at least two distinct mechanisms, or a single mechanism
  and the row that leaves it as it stands — each row naming the `file:line` it read and carrying its rubric and its
  points, and repeats the verdict and clause the queue printed rather than a summary of its own
- **Case**: `shaping#theConsumerProposesFromTheItemsOwnStatement`

#### Scenario: The set carries two distinct mechanisms and the row that leaves it

- **WHEN** the consumer proposes a reshape
- **THEN** the proposal holds at least two rows explaining the symptom by different mechanisms, or one row and the row
  that leaves the item as it stands, and a single shape is not a proposal
- **AND** two rows that differ only in wording are one shape, so a set is never padded to reach the count
- **Case**: `shaping#theSetCarriesTwoDistinctMechanisms`

#### Scenario: The one-mechanism case is stated in the contract

- **WHEN** the requirement and the reader that obeys it are read together
- **THEN** the requirement states the case where only one mechanism explains the symptom — the set is that row and
  the row that leaves the item as it stands — in the same words the reader uses, so no proposal is refused for
  holding fewer than two distinct mechanisms
- **Case**: `shaping#theOneMechanismCaseIsStated`

#### Scenario: Every row is priced by the rubric

- **WHEN** a row is laid out for the owner
- **THEN** it states the proven cause the shape removes, its cost in files and gate minutes, and the residue the item
  still owes afterwards, each read off a pointer or a measurement and never off a wish
- **Case**: `shaping#everyRowIsPricedByTheRubric`

#### Scenario: The duplicate row is decided by the tracker, not by the reader

- **WHEN** a row proposes a child
- **THEN** whether that child already exists is decided by the fingerprint the tracker's own tooling computes and by
  its `nvid` markers, so a row whose child stands in the tracker is a pointer to that item and not a second filing
- **Case**: `shaping#theDuplicateRowIsDecidedMechanically`

#### Scenario: The set ends in the queue's own score block

- **WHEN** the consumer presents the set
- **THEN** it carries the marked block the decision queue's sheets carry, one row per shape with its points, its
  outcome and the clause the number rests on, the row that leaves the item as it stands included on the same scale
- **AND** the block is checked by the reader the queue already has, before the set is presented
- **Case**: `shaping#theSetIsScoredInTheQueuesBlock`

#### Scenario: Nothing is written before the owner chooses

- **WHEN** the consumer has proposed a reshape and no owner has chosen
- **THEN** no label, comment, state and no child item exists that the proposal alone did not ask for, and the item
  still carries the shaping label and its statement
- **Case**: `shaping#theConsumerWritesNothingBeforeTheOwnerChooses`

#### Scenario: The approved reshape leaves through the writers that already exist

- **WHEN** the owner chooses a proposal
- **THEN** each child is filed with `tools/issues/create.sh` — as a tier-A finding when it carries a cause, never
  shape-less — and the item's new shape is recorded by `tools/issues/update.sh`, whose write takes the shaping
  label off, so the queue no longer lists it
- **Case**: `shaping#theApprovedReshapeLeavesThroughTheExistingWriters`
