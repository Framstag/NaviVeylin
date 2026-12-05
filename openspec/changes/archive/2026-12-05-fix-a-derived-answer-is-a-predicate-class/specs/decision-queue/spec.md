## MODIFIED Requirements

### Requirement: An answer is recorded on the item before any state changes

A decision SHALL be recorded as a comment on the item before the state that marks the item as awaiting it is
touched, and an answer that names no decision SHALL write nothing. The order is what makes the record readable when
a later step fails: the state alone is the defect, the answer alone is a decision nobody has applied. A typed answer
names its decision with `--decision`; a derived answer names the one the predicate printed, so the text is required
of a typed answer and SHALL NOT be accepted beside a derived one — an answer is one call, and the text it records is
the answer's, not a second claim beside it.

#### Scenario: The answer lands first

- **WHEN** a decision is answered
- **THEN** the decision is posted as a comment on the item and only then are the labels changed
- **Case**: `answer#continueReturnsTheItemToTheQueue`

#### Scenario: An answer without a decision is refused

- **WHEN** the answer verb is called with no decision text and no derivation
- **THEN** it stops as a usage error and writes nothing
- **Case**: `answer#requiresTheDecisionText`

### Requirement: An answer performs the transition it implies

The answer verb SHALL perform the transition the answer implies, and only that one: returning the item to the
queue, moving it to the device lane, or closing it as a decision not to act. A closure SHALL carry a reason and its
evidence, and every write SHALL go through the tooling's existing writers, so the reserved-label refusal and the
closed vocabulary apply unchanged. The outcome SHALL be the one the caller's verb names, or — with `--derive` — the
one the predicate class answers from the item's own record; the transition, the comment and the marker a park carries
SHALL be the same writes on both paths, so an outcome is read by every reader of an answer whichever path wrote it.

#### Scenario: Continuing returns the item to the queue

- **WHEN** the answer continues the work
- **THEN** the decision label is removed and the hold is replaced by the queue's own state, so the next run may
  take the item
- **Case**: `answer#continueReturnsTheItemToTheQueue`

#### Scenario: A device answer moves the item to the device lane

- **WHEN** the answer says the missing evidence needs a device
- **THEN** the decision label is removed and the item carries the profile's device state, which the pre-screen
  reports as the device verdict rather than as work
- **Case**: `answer#deviceMovesToTheDeviceLane`

#### Scenario: A decision not to act closes the item

- **WHEN** the answer closes the item as not to be done
- **THEN** the decision label is removed and the item is closed in the settled state a person's decision records,
  with its reason and evidence
- **Case**: `answer#retireClosesAsRetired`

#### Scenario: A closure needs its evidence

- **WHEN** a decision not to act is answered without evidence
- **THEN** the answer verb refuses before writing anything
- **Case**: `answer#retireClosesAsRetired`

## ADDED Requirements

### Requirement: A derived answer takes its outcome from a predicate class

A decision the tree can decide SHALL be answerable without a person naming the outcome: `tools/issues/answer.sh
--derive` SHALL take the outcome from the predicate class `issues_derive_answer` in `tools/issues/lib.sh`, which
answers the first of three clauses that holds over the item's own record — the escalation the item carries, then the
decision a person typed beside it — in this order: `retire`, when the change the record names is archived under
`openspec/changes/archive/` with a green gate tally that change's evidence carries; `continue`, when a path the
record names is absent from the tree, by the classifier the stale-citation repair already reads; `park`, when the
`#N` the record names is an item the tracker still holds open. The class SHALL answer every clause it is reached by
and SHALL record the verdicts in the answer's comment, on the marker `ISSUES_PREDICATE_MARKER` beside the answer's own
marker and the park's, so a reader who disagrees with the answer reads which clause decided and on which clause each
other failed. When no clause holds, the class SHALL hold no outcome and the verb SHALL refuse — exit 3, no comment and
no state written — with a refusal that names every clause and the reason it failed. `--derive` SHALL be refused beside
an outcome verb or beside `--decision`, because the verb says a person judged the outcome and the derived path exists
because nobody did.

#### Scenario: A record the tree does not entail is refused, and nothing is written

- **WHEN** `--derive` is called on an item whose record names no change, no absent path and no open item, while the
  class registers no predicate
- **THEN** the verb exits 3, the item gains no comment and no state change, and the refusal names all three clauses
  with the reason each failed
- **Case**: `answer#deriveRefusesWhenNoPredicateHolds`

#### Scenario: A derivation and a verb are not one call

- **WHEN** `--derive` is passed beside `--park`, or beside `--decision <text>`
- **THEN** the verb stops as a usage error and writes nothing, because one call names one answer
- **Case**: `answer#deriveRefusesBesideAVerb`
