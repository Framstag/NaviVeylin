## MODIFIED Requirements

### Requirement: A tier-B finding names a change that is ready, and its forks are answered on the item

A tier-B finding SHALL be refused unless its change passes the project's readiness check, and its answered forks
SHALL be written to the item as comments before any state label is written, so that the worker's package carries
the answer beside the question it settles. Every entry of `questions` SHALL be an object carrying its question and
its decision, and an entry of any other type SHALL be refused by name, because a bare string passes a count of the
array and records no answer.

#### Scenario: A change that is not ready is refused

- **WHEN** the named change's readiness check reports any refusal
- **THEN** the writer exits 3 with `change-not-ready`, quotes the checker's verdict line, and creates no issue
- **Case**: `create#aChangeThatIsNotReadyIsRefused`

#### Scenario: A ready change with answered forks is filed

- **WHEN** the named change reports `ok` and the finding carries its questions with their decisions
- **THEN** the item is created, one comment carries the question and its answer in the form
  `tools/issues/answer.sh` records, and the item carries no decision label
- **Case**: `create#aTierBIsFiledWithItsDecisions`

#### Scenario: A tier-B finding with no recorded fork is refused

- **WHEN** a tier-B finding carries no `questions`, or a question with no decision
- **THEN** the writer exits 3 with `decision-missing`, because a worker that reads `recorded: none` re-derives the
  fork it was supposed to be handed
- **Case**: `create#aTierBWithNoDecisionIsRefused`

#### Scenario: A question that is not an object is refused

- **WHEN** a tier-B finding's `questions` carries an entry that is not an object with a `question` and a `decision`
- **THEN** the writer exits 3 with `question-shape`, names the entry, and creates no issue, because a plain string
  passes a count of the array and records no decision at all
- **Case**: `create#aTierBWithStringQuestionsIsRefused`
