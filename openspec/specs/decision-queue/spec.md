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
a later step fails: the state alone is the defect, the answer alone is a decision nobody has applied.

#### Scenario: The answer lands first

- **WHEN** a decision is answered
- **THEN** the decision is posted as a comment on the item and only then are the labels changed
- **Case**: `answer#continueReturnsTheItemToTheQueue`

#### Scenario: An answer without a decision is refused

- **WHEN** the answer verb is called with no decision text
- **THEN** it stops as a usage error and writes nothing
- **Case**: `answer#requiresTheDecisionText`

### Requirement: An answer performs the transition it implies

The answer verb SHALL perform the transition the answer implies, and only that one: returning the item to the
queue, moving it to the device lane, or closing it as a decision not to act. A closure SHALL carry a reason and its
evidence, and every write SHALL go through the tooling's existing writers, so the reserved-label refusal and the
closed vocabulary apply unchanged.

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
states — full, partial or no, with the residue named — and the observable that would show it worked. It SHALL also
state, in one word, the **outcome** the score block reads it under: one of `full`, `recounts`, `partial` or `no`, the
same reading as its verdict line said in the vocabulary the block's brackets use. Its risk SHALL be a level with the
clause that sets it, plus what happens if it is wrong and unnoticed, who it hits, whether it can be undone and what
would catch it. Deciding nothing SHALL be priced beside the options and SHALL carry an outcome of its own.

#### Scenario: An option states what the owner ends up with

- **WHEN** an option is laid out for the owner
- **THEN** it states the deliverable in the owner's words, before the mechanism that produces it
- **Case**: `decisions#everyOptionSaysWhatTheOwnerGetsAndWhatItRisks`

#### Scenario: An option says whether the observation is closed

- **WHEN** an option is laid out
- **THEN** it says full, partial or no, and names what remains broken, parked or asked
- **Case**: `decisions#everyOptionSaysWhatTheOwnerGetsAndWhatItRisks`

#### Scenario: An option names the outcome its number is bracketed by

- **WHEN** an option is laid out
- **THEN** its block carries an `Outcome` line holding one of `full`, `recounts`, `partial` or `no`, the word the
  score block's own row repeats
- **AND** the skeleton a reader fills carries that line, and the sheet's rule document names it
- **Case**: `decisions#everyOptionCarriesAScore`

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
states and never averaged from its two views, and the sheet SHALL end in one **marked** block — the line
`<!-- decision-scores -->` above a table of option, points, outcome and anchor — so the numbers are found rather than
guessed at as "the last table". Each row's outcome SHALL be one of `full` (8–10), `recounts` (6–7), `partial` (4–5)
or `no` (0–3), the rubric's own brackets, and the row's number SHALL fall inside the bracket its outcome names: a
number outside it SHALL make the sheet invalid, SHALL escalate the item rather than answer it, and SHALL name the row,
the number and the bracket. A row SHALL carry the clause behind its number, and one carrying none SHALL escalate the
same way. The recommended option SHALL hold the highest score, `do nothing` SHALL be scored on the same scale, and no
row SHALL carry a number without the clause behind it. A sheet carrying no marked block SHALL answer exactly as it
stands: the block is how a sheet becomes parseable, never a condition on answering an item.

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

#### Scenario: The marked block is read row by row

- **WHEN** a sheet's last block is preceded by `<!-- decision-scores -->` and carries one row per option with its
  points, outcome and anchor
- **THEN** the block's reader prints one row per option with the points and the outcome that row names
- **AND** it prints the count of valid rows, so a caller reads the numbers instead of re-parsing the table
- **Case**: `decisions#theScoreBlockIsParsed`

#### Scenario: A number outside its own bracket escalates rather than answers

- **WHEN** a row names `partial` and carries `9`, a number outside that outcome's 4–5
- **THEN** the sheet is invalid, the reader escalates instead of answering the item, and its message names the row,
  the number and the bracket its own columns imply
- **Case**: `decisions#aNumberOutsideItsBracketEscalates`

#### Scenario: A sheet carrying no block still answers

- **WHEN** a sheet written before the block existed, or laid out by a reader that writes none, is checked
- **THEN** it is not refused, and the reader says the sheet answers as it stands
- **Case**: `decisions#aSheetWithoutTheBlockStillAnswers`

### Requirement: The answer records what the fork's own recommendation would have answered

An answer SHALL record, beside the outcome the person performed, what the fork's recommendation would have
answered — both halves even when none was made (`fired: no`, `would-have-answered: none`). The recommendation comes
from the escalation comment that poses the fork, on a `<!-- recommend: <outcome> -->` line naming one of the four
outcomes, or from `--recommended`, which SHALL win over the marker. Anything else SHALL be a usage error writing
nothing, and nothing SHALL read the lines back.

#### Scenario: A fork that recorded its recommendation is answered

- **WHEN** the escalation comment carries `<!-- recommend: device -->` and the person answers `--park`
- **THEN** the answer comment carries `Shadow-would-have-fired: yes`, `Shadow-would-have-answered: device` and
  `Shadow-answered: park`, and no state changes because of those lines
- **Case**: `answer#theForkRecommendationIsReadFromItsEscalation`

#### Scenario: A stated recommendation outranks the marker

- **WHEN** the escalation carries a marker and the answer also states `--recommended <another outcome>`
- **THEN** the comment names the stated outcome, and the person's own outcome stands beside it
- **Case**: `answer#theStatedRecommendationWinsOverTheMarker`

#### Scenario: An answer with no recommendation still records the sample

- **WHEN** the person answers a fork whose escalation carries no marker and states none
- **THEN** the comment carries `Shadow-would-have-fired: no`, `Shadow-would-have-answered: none` and
  `Shadow-answered: <the outcome performed>`
- **Case**: `answer#aShadowWithNoStatedOutcomeRecordsNoFiring`

#### Scenario: A recommendation outside the four outcomes is refused

- **WHEN** `--recommended` names anything but continue, device, park or retire
- **THEN** the verb stops as a usage error, names the four outcomes it takes, and writes nothing
- **Case**: `answer#aShadowOutcomeOutsideTheFourIsRefused`

### Requirement: A sheet's rank verdict is read from the profile, not from the sheet's reader

`tools/issues/decision-sheet-check.sh` SHALL print, as its **last** line, one rank verdict about the sheet:
`auto-answer: fires — <option> outcome=<outcome> points=<n> runner-up=<n> delta=<n>` or `auto-answer: none — <clause>`.
The thresholds SHALL come from the project profile's `decisionScores.autoAnswer`: the points a winner must carry, the
margin it must hold over the runner-up, the floor a row must reach before it counts as a contender, and the outcomes
the rule may perform. No skill SHALL restate those numbers — each SHALL cite the key. A profile carrying no such
section, or a value left empty, SHALL be named in the verdict as answering nothing, and the line SHALL NOT change the
reader's exit code.

#### Scenario: A project that has not earned the threshold answers as it does today

- **WHEN** the profile carries no `decisionScores.autoAnswer` section and the sheet is decisive
- **THEN** the verdict names the missing section rather than reporting a close sheet, the reader exits 0, and the
  sheet is presented
- **Case**: `decisions#aProfileWithoutTheSectionAnswersNothing`

#### Scenario: A sheet with no score block is answered as it stands

- **WHEN** a sheet carries no `<!-- decision-scores -->` block
- **THEN** the verdict names the absent block, the exit code stays 0, and the sheet is presented exactly as the
  answer path presents it today
- **Case**: `decisions#aSheetWithoutTheBlockStillAnswers`

### Requirement: The rule fires only on a sheet that agrees with itself and names the row it recommends

The verdict SHALL be `fires` only where the score block agrees with itself, the winner clears `winner`, the runner-up
reaches `runnerUpFloor`, the margin reaches `delta`, the outcome the sheet's `<!-- recommend: <outcome> -->` line names
is one the profile's `outcomes` enables, and the row read as the winner is the row the sheet's own
`**Recommendation: <option>**` line names. Every other reading SHALL be `none` with a clause naming what was read —
including a recommendation that names another row, and a sheet that states no recommendation line at all.

#### Scenario: A decisive sheet is answered by the rule

- **WHEN** a sheet carries `<!-- recommend: park -->`, `**Recommendation: A**` and rows `A | 9 | full` and
  `B | 5 | partial`, and the profile records `winner: 8`, `delta: 2`, `runnerUpFloor: 4`,
  `outcomes: ["park", "retire"]`
- **THEN** the verdict is `auto-answer: fires — A outcome=park points=9 runner-up=5 delta=4 (winner>=8 delta>=2
  runner-up>=4)` and the reader exits 0
- **Case**: `decisions#theRuleAnswersTheSheetThatClearsIt`

#### Scenario: A margin short of the delta names the margin it read

- **WHEN** that sheet's rows are `A | 8 | full` and `B | 7 | recounts` against the same profile
- **THEN** the verdict is `auto-answer: none — the winner holds 1 over the runner-up, below the margin 2` and the
  sheet is presented, so a fork a hair apart stays the owner's
- **Case**: `decisions#theRuleNamesTheMarginItFellShortOf`

#### Scenario: A padded weak row buys no margin

- **WHEN** that sheet's rows are `A | 9 | full` and `B | 3 | no` against the same profile
- **THEN** the verdict is `none`, its clause names the contender floor the runner-up fell below, and no answer is
  written by the rule
- **Case**: `decisions#theRuleCountsNoContenderBelowItsFloor`

#### Scenario: An outcome the profile holds back is the owner's

- **WHEN** a decisive sheet recommends `continue` while the profile's `outcomes` names `park` and `retire` only
- **THEN** the verdict is `none`, its clause names the outcome the rule withheld, and the sheet is presented
- **Case**: `decisions#theRuleHoldsBackAnOutcomeTheProfileDoesNotEnable`

#### Scenario: A transition is not read off another row's win

- **WHEN** a sheet's rows are `A | 9 | full` and `B | 5 | partial` while its `**Recommendation: B**` line names the
  row that did not win
- **THEN** the verdict is `none`, its clause names both rows, and the fork is the owner's
- **Case**: `decisions#theRuleDoesNotReadATransitionOffAnotherRowsWin`

### Requirement: A fired verdict is answered without a question, and records the arithmetic it rests on

Where the verdict is `fires` for an outcome the profile enables, the sheet SHALL be answered through
`tools/issues/answer.sh` without being presented for a choice, and the answer's decision text SHALL carry the reader's
`row:` lines and its verdict line, so a person reproduces the decision from the comment. Where the verdict is `none`,
and for every sheet the reader refuses for contradicting itself, the sheet SHALL be presented with that clause as
today. The checker SHALL remain a reader: it SHALL write no answer, no comment and no label.

#### Scenario: The answer carries the rows that made it fire

- **WHEN** the verdict is `fires` for `park` and the answer is written
- **THEN** the answer comment's decision text holds each `row: <option> points=<n> outcome=<o>` line and the
  `auto-answer: fires — …` line itself, and no marker beyond those the answer verb already writes is introduced
- **Case**: `decisions#theRuleAnswersTheSheetThatClearsIt`
