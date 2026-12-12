## MODIFIED Requirements

### Requirement: Each block class is one function of the step's record

Each block class SHALL be one function of the step's record, and the function SHALL be the core's: the `classify` verb
of `tools/loop/core/` SHALL answer, from the record it is handed, the class a site blocks the item with and the one
reason that site writes, and `class_<name>` in `tools/loop/evidence.sh` SHALL be the entry that hands the record over and
prints that answer, writing no global, so a class is proved without starting its arm. The record SHALL carry the facts a
class decides on — the child, the recorded difference, the process tied to it — `null` when a source carries nothing.
A class the core does not carry, a site the class does not know and a field the record does not carry SHALL each be a
refusal with status 2 and no verdict on stdout. `block()` SHALL stay unchanged while the arms keep their writes.

#### Scenario: The outside-write class returns the reason its four sites write

- **WHEN** the record carries a child, a difference the run recorded and the process it could tie to that difference, and
  the class `outside-write` is asked for each of its four sites — the review round, a child the run started, the round-2
  worker and the round-2 tail worker
- **THEN** each answers the class `outside-write` and the reason that site writes today, verbatim: the review round's
  discarded-round wording, a child's naming the child the record carries, and the round-2 worker's carrying no
  attribution where its site reads none
- **AND** the three globals `block` writes and the review's own verdict are untouched by every one of the four, and a
  site the class does not know exits 2 and returns no verdict
- **Case**: `block#outsideWriteIsOneFunctionOfTheRecord`

#### Scenario: The core answers every class and its reason from the record

- **WHEN** the core's classifier is asked for one site of each of the ten classes, and for the record's own facts
  (the difference the run recorded, the words the committing arm counted)
- **THEN** each answer's first line is the class that site blocks the item with and its second is the one sentence that
  site writes, with the record's values inside it where the shell put them
- **AND** a class the core does not carry, a site the class does not know and a field the record does not carry are
  each refused with status 2, one line naming what is wrong, and nothing on stdout
- **Case**: `core#theClassifierAnswersEveryClassThatBlocks`

#### Scenario: The shell entry hands the record to the classifier

- **WHEN** `step_classify` is called with a class, a site and the facts that site records
- **THEN** the `stop_reason` and `blocked_reason` it blocks with are the class and the reason the core answers for the
  same record, so the shell keeps no second copy of a sentence
- **Case**: `core#theShellEntryHandsTheRecordOver`
