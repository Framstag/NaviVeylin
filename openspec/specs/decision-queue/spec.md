# decision-queue — a decision a person owes has a queue and an answer

## Purpose

The loop escalates an item when it reaches something only a person may decide: it marks the item as awaiting a
decision, records the work already done, and takes the next candidate. What it never had was the other half — a
way to see what awaits an answer and a way to answer it. `guidelines/Backlog.md` names this lane as change 7,
`decision-queue`, in the state **named, not written**, and measured 2026-10-20 the cost was concrete: twelve items
carried the decision label against a cap of three, so the loop refused to start, and no documented means existed to
answer any of them.

## Requirements

### Requirement: The queue names what awaits a decision and what each item asks

The tooling SHALL list every item that carries the decision label and SHALL print, for each, the statement the
item itself carries — the question the escalation recorded — rather than a summary of it. An item whose escalation
left no statement SHALL be named as carrying none, so a boilerplate escalation is visible instead of passing as a
question.

#### Scenario: The queue prints the recorded question

- **WHEN** the queue is asked for the items that await a decision
- **THEN** one entry per item carrying the decision label is printed, each with the item's number, its title and
  the question its own last statement carries
- **Case**: `decisions#listsTheQueueAndItsQuestions`

#### Scenario: An item with no recorded statement is named as such

- **WHEN** an item carries the decision label but no comment
- **THEN** the queue prints it and says that no question is recorded for it
- **Case**: `decisions#listsTheQueueAndItsQuestions`

#### Scenario: An empty queue is not a failure

- **WHEN** no item carries the decision label
- **THEN** the queue says so and exits 0, because a stopped clock is not a failed clock
- **Case**: `decisions#emptyQueueIsNotAnError`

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

### Requirement: An item that awaits no decision cannot be answered

The answer verb SHALL refuse an item that does not carry the decision label, because answering is not the way to
re-open a refuted item or to close a fixed one — those have their own paths and their own gates.

#### Scenario: A hold is not answerable

- **WHEN** the answer verb is given an item that is on hold without the decision label
- **THEN** it refuses with the reason and writes nothing
- **Case**: `answer#refusesWhatIsNotADecision`

### Requirement: An escalation carries the question with its options

An escalation SHALL carry the question, so its reader can decide from the item alone. The worker's report SHALL
state the question, the options in their order and the recommendation, and the escalation the run writes SHALL
include it beside the reason and the evidence it already records.

#### Scenario: A skip that reaches a decision carries it

- **WHEN** a worker's skip verdict is one that needs a decision
- **THEN** the escalation comment on the item contains the question the worker stated
- **Case**: `run#skipEscalationCarriesTheDecision`

#### Scenario: The worker prompt requires the field

- **WHEN** a worker reads its prompt
- **THEN** the fields the run reads back include the decision, with what it must contain
- **Case**: `prompt#workerNamesTheDecisionField`

### Requirement: The question is the sentence the escalation asks, not its verdict word

The question an item carries SHALL be read as the first line the escalation marks `**The decision:**`, and only a
comment without that marker SHALL fall back to its first non-empty line. The run writes its verdict word above
the sentence, so a reader that takes the first non-empty line answers — and binds an answer to — a verdict.

#### Scenario: The queue prints the sentence

- **WHEN** the queue is asked for an item whose escalation comment opens with its verdict word
- **THEN** the question it prints is the `**The decision:**` sentence, not the verdict word above it
- **Case**: `decisions#theQuestionIsNotTheVerdictWord`

#### Scenario: An answer binds to the sentence

- **WHEN** an answer is recorded on such an item
- **THEN** the question the answer names is that sentence, so a bare option number is readable beside the list it
  answered
- **Case**: `answer#theAnswerQuotesTheQuestionNotTheVerdictWord`

#### Scenario: The package pairs an older answer with the sentence

- **WHEN** a work package pairs an answer written before the answer path recorded its question with the comment
  that stood as that question
- **THEN** the question it carries is that comment's sentence, not its verdict word
- **Case**: `WorkPackage#questionIsNotTheVerdictWord`

### Requirement: The queue reads the whole labelled set, and refuses a set it could not cover

The queue SHALL read every item carrying the decision label rather than a fixed number of the tracker's newest
items, and, in the human form, SHALL state the set its count was taken over beside the number of items it lists.
It SHALL refuse, printing no count, a read that came back full at the window it asked for — such a read may have
had items cut off it — and the refusal SHALL name the set the tracker counted and the read it got instead.

#### Scenario: An item older than any fixed page is still listed

- **WHEN** the tracker holds more items than the window the queue used to name, and the oldest item carrying the
  decision label sits outside that window
- **THEN** the queue lists it with the question it carries, beside the newest one, and prints the set its count was
  taken over
- **Case**: `decisions#theOldestQueuedItemIsListed`

#### Scenario: A read that could not cover the set is refused

- **WHEN** the items carrying the decision label outnumber the count the tracker reported before the read
- **THEN** the queue refuses with exit 3, naming the count and the read it got instead, and prints no count of items
  awaiting a decision
- **Case**: `decisions#aReadThatCannotCoverTheSetIsRefused`

### Requirement: A park writes its answer and moves no label

The answer verb SHALL accept a park as an outcome that records the decision through the same writer as every other
answer and performs no transition: no label, no status, no close. The item SHALL therefore keep the decision label,
stay answerable and stay in the queue, and the queue SHALL print `parked: <the decision's first clause>` where the
question stood, because the fork is settled and the condition is what a reader needs now.

A park SHALL be recognised by a mark only a park writes, and not by the answer's shape alone. The shape says what a
comment is, not who wrote it: the filing path records a tier-B finding's answered forks in exactly that shape, and the
decision label can reach such an item afterwards, so an answer without the mark SHALL be an item that still awaits the
fork its answer names — its entry is that question, read out of the answer's own marker.

It is the fourth outcome, the one the requirement 'An answer performs the transition it implies' does not name —
that requirement's three outcomes (returning the item to the queue, moving it to the device lane, closing it as a
decision not to act) are the ones that move — and the one case the requirement 'The queue names what awaits a
decision and what each item asks' does not print as a question: a parked item's entry is the condition it waits
for.

#### Scenario: A park writes its answer and moves no label

- **WHEN** the answer verb is called with the park outcome and a decision
- **THEN** the answer is posted as a comment carrying the decision, the marker that binds it to the question it
  answers, and the mark only a park writes, the item keeps the decision label and the status it already carries, and no
  label or status write and no close is performed
- **Case**: `answer#parkWritesTheAnswerAndKeepsTheMode`

#### Scenario: A parked item prints the condition it waits for

- **WHEN** the queue is asked for an item whose last statement is such a park
- **THEN** the item is still listed and still counted, and its entry reads `parked: <the decision's first
  clause>` instead of the question the park has settled
- **Case**: `decisions#aParkedItemIsListedAsParked`

#### Scenario: An answered creation is not a parked item

- **WHEN** the last statement on an item carrying the decision label is an answer that carries no park's mark — the
  shape the filing path writes for a tier-B finding's answered forks
- **THEN** the item is still listed and still counted, and its entry is the question that answer binds, never
  `parked: …`, because nobody parked it and the fork its answer names is still open
- **Case**: `decisions#anAnsweredCreationIsNotAParkedItem`

### Requirement: Every writer and reader of an answer's shape reads one home

The two halves an answer is made of — the `Decision: ` line the decision is recorded on, and the `<!-- answers: … -->`
marker that binds it to the question it answers — SHALL be defined once, in the engine's shared library, and every
writer SHALL read them from there: the answer verb, the decision queue and the filing path that records a tier-B
finding's answered forks on the item it files. Mutating either definition SHALL move every comment written from it, so
the shape a writer records is the shape the reader reads rather than a copy that can drift from it.

#### Scenario: The filing path writes the answer's shape from the one home

- **WHEN** a tier-B finding's answered forks are recorded on the item it files
- **THEN** the comment carries both halves of the answer's shape read from the shared library — mutating either
  definition changes what the filing path records — and it binds each decision to the question it settles with the
  same marker the queue reads
- **Case**: `create#theAnswerShapeIsWrittenFromTheConstants`

### Requirement: An option states what the owner gets, whether it solves it, and its risk

Every option an answer lays out SHALL state the deliverable it produces, whether it closes the observation the item
states — full, partial or no, with the residue named — and the observable that would show it worked. Its risk SHALL be
a level with the clause that sets it, plus what happens if it is wrong and unnoticed, who it hits, whether it can be
undone and what would catch it. Deciding nothing SHALL be priced beside the options.

#### Scenario: An option states what the owner ends up with

- **WHEN** an option is laid out for the owner
- **THEN** it states the deliverable in the owner's words, before the mechanism that produces it
- **Case**: `decisions#everyOptionSaysWhatTheOwnerGetsAndWhatItRisks`

#### Scenario: An option says whether the observation is closed

- **WHEN** an option is laid out
- **THEN** it says full, partial or no, and names what remains broken, parked or asked
- **Case**: `decisions#everyOptionSaysWhatTheOwnerGetsAndWhatItRisks`

#### Scenario: A risk is a level with its clause and the four fields

- **WHEN** an option's risk is stated
- **THEN** it carries the level, the clause that sets it, what happens if it is wrong and unnoticed, who it hits,
  whether it can be undone and what would catch it
- **Case**: `decisions#everyOptionSaysWhatTheOwnerGetsAndWhatItRisks`

#### Scenario: Deciding nothing is priced

- **WHEN** the options' risks are compared
- **THEN** a row for deciding nothing carries what continues while the item waits
- **Case**: `decisions#everyOptionSaysWhatTheOwnerGetsAndWhatItRisks`

### Requirement: The answer is presented once, verdict first, and the listing answers what waits

The reader SHALL present one sheet in one message after a single batched read pass, with the fork, the
recommendation and what would prove it solved above the item's state and options, and SHALL report no progress between
the reads. It SHALL ask once, in a question whose choices name what each option gets and whose context carries the
risks. Asked which decisions wait, it SHALL print the listing and ask nothing; one waiting item SHALL be answered
without a question.

#### Scenario: The sheet leads with the verdict

- **WHEN** the sheet is laid out
- **THEN** the fork, the recommendation and what would prove it solved stand above the item's state and its options
- **Case**: `decisions#theSheetLeadsWithTheVerdict`

#### Scenario: The sheet is the first thing after the reads

- **WHEN** the reader has read the item and verified its claims
- **THEN** the next thing the owner sees is the sheet, and no turn reports progress in between
- **Case**: `decisions#theSheetIsTheFirstThingAfterTheReads`

#### Scenario: The listing is the answer to what waits

- **WHEN** the owner asks which decisions are waiting, or exactly one item waits
- **THEN** the queue is printed and stopped at, or the single item's sheet is presented, and no question is asked
  about which item
- **Case**: `decisions#theListingIsTheAnswerToWhichAreWaiting`

### Requirement: An option carries a score, and the deltas between options are readable

Every option the sheet offers SHALL carry an integer score from 0 to 10, read off the criteria the sheet already
states and never averaged from its two views, and the sheet SHALL print one table of option, name, points and what set
the number as its last block. The recommended option SHALL hold the highest score, `do nothing` SHALL be scored on the
same scale, and no row SHALL carry a number without the clause behind it.

#### Scenario: Every option is scored, and deciding nothing is one of them

- **WHEN** the sheet presents three options and the fourth outcome
- **THEN** each row carries an integer from 0 to 10 in the score table
- **AND** `do nothing` is one of the rows, on the same scale
- **Case**: `decisions#everyOptionCarriesAScore`

#### Scenario: The deltas are read, and the recommendation holds the highest score

- **WHEN** the sheet's rows are compared
- **THEN** a gap of one point is a tie that names the clause breaking it, a gap of two or three is "clearly worse",
  and a gap of four or more says the row was carried rather than offered
- **AND** a rejected option scoring higher than the recommendation is refused, with the half that moved named
- **Case**: `decisions#theScoreTableReadsItsDeltas`

#### Scenario: The score is read off the sheet's own columns, never averaged from its two views

- **WHEN** a row's number disagrees with the option's own verdict line, risk or strategic reading
- **THEN** the number changes rather than the columns
- **AND** the two views stay two views, with no average of them called a score
- **Case**: `decision-queue#everyOptionCarriesAnExampleAndTwoViews`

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
