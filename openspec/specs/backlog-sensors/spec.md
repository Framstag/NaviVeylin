# backlog-sensors Specification

## Purpose

Checks that a project declares run on their own schedule, report a condition as a verdict, and keep the
tracker honest: a broken build, a size that grew past its bound or a coverage that fell below its floor
becomes exactly one issue, which is closed when the condition clears and reopened if it returns.

## Requirements

### Requirement: A check is a declared row, not a script

Every check SHALL be declared as a row naming the command to run, how often it runs, the bound the
measurement is compared against, how many consecutive runs are needed before its verdict counts, the kind
and area its issues carry, and whether it owns the issue's closing.

#### Scenario: A row is the whole definition

- **WHEN** a check is added
- **THEN** nothing but its row changes, and the run's selection, comparison and reporting work from the row

#### Scenario: A row without a bound is refused

- **WHEN** a declared check carries no bound, or no consecutive count
- **THEN** it is refused with a reason naming the missing field, so a check cannot be a bare reporter

#### Scenario: Every declared check names its own label

- **WHEN** the declared checks are inspected
- **THEN** each carries the label that identifies it, so the issues one check produced are one query

### Requirement: A check reports one of three outcomes, and only clearing closes

A check's run SHALL end in exactly one of three outcomes — the condition is present, the condition has
cleared, or the check failed to determine anything — and SHALL NOT close an issue unless the condition has
demonstrably cleared. A clearing finding SHALL carry the identity the item's own body record declares, and
SHALL name the check's own identity only when no item records a condition.

#### Scenario: The condition is present

- **WHEN** a check measures past its bound for the required number of consecutive runs
- **THEN** its issue is created, or the existing one is reopened or annotated, with the measurement

#### Scenario: The condition has cleared

- **WHEN** a check measures inside its bound for the required number of consecutive runs
- **THEN** the measurement is recorded on the issue and the issue is closed, naming the clearing
  measurement as its evidence, and the finding's identity is the one the issue's own condition record
  declares rather than the identity of the measurement that found it green
- **Case**: `sensors#aRecordedConditionParsesToItsObject`

#### Scenario: A row whose condition is simply absent says so

- **WHEN** a row's command finds no condition to report — the build is green, no change of the owner's is in
  conflict
- **THEN** it reports a clear naming its own identity, so "the condition is absent" reaches the tracker's
  history as a verdict rather than as the row's silence: a clear whose identity no open condition issue
  carries is recorded on the row's own record issue, under the row's label and the state the registry declares
  for records, and never closed by the lifecycle — so the report reads the row as one that ran and was green
  rather than as one that never ran
- **Case**: `run#aClearWithNoIssueReachesTheRecord`

#### Scenario: The report tells a green row from one that never ran

- **WHEN** the rows are reported and one row's measurements are on its record issue while another row has no
  measurement anywhere
- **THEN** the first prints its newest measurement with its verdict and is not flagged as stale, and the
  second is the one reported as never measured, so the two are distinguishable
- **Case**: `report#aGreenRowIsNotNever`

#### Scenario: A row's record is not a condition

- **WHEN** a check reads the conditions its issues record, so that it can report a cleared condition under the
  identity that issue holds
- **THEN** the row's own record issue is not among them, because its marker is not a condition's fingerprint
  and the lifecycle never reopens or closes it
- **Case**: `lib#theRecordIsNotACondition`

#### Scenario: The check itself failed

- **WHEN** a check crashes, cannot reach its input, or produces an unreadable result
- **THEN** its run reports failure, nothing is written to the tracker, and no issue is closed — a broken
  check must not read as a cleared condition

#### Scenario: Failing is not clearing

- **WHEN** two runs end, one with a failed check and one with a cleared condition
- **THEN** their effects on the tracker differ, and the report distinguishes them

#### Scenario: A red build is not a failed check

- **WHEN** the record published for the commit under test comes from a build that did not complete
  successfully
- **THEN** the rows that read the build's own outputs SHALL NOT be attempted for it, so no such row reports
  the third outcome and the run fails for a reason that belongs to a check rather than to the build
- **Case**: `workflow#aRedRecordRunsNoRecordRow`

### Requirement: Identity is finer than the check that produced it

A check's label SHALL scope which issues it owns, and a distinct condition under the same check SHALL be a
distinct issue, so that a second cause is not reported against the first cause's record.

#### Scenario: The same condition returns

- **WHEN** a condition whose fingerprint matches a closed issue reappears
- **THEN** that issue is reopened rather than a second one created, and its recurrence count increases

#### Scenario: A different cause under the same check

- **WHEN** the same check detects a condition whose fingerprint matches nothing
- **THEN** a new issue is created, because it is a different cause with the same owner

#### Scenario: The condition is still present

- **WHEN** a check detects a condition whose issue is already open
- **THEN** the new measurement is recorded on that issue and no second issue is created

### Requirement: A check never reverses a person's decision

A check SHALL reopen only an issue that was closed as a completed fix, and SHALL leave an issue a person
closed as a decision not to act alone, reporting the condition instead.

#### Scenario: A completed fix recurs

- **WHEN** a condition returns and its issue was closed as a completed fix
- **THEN** the issue is reopened, because the fix did not hold, and the recurrence is recorded

#### Scenario: A decision not to act recurs

- **WHEN** a condition returns and its issue was closed as a decision not to act
- **THEN** the issue is not reopened and the measurement is recorded as a comment, so the tooling does not
  overrule the owner

#### Scenario: The recurrence is visible as a count

- **WHEN** an issue has been reopened one or more times
- **THEN** its record carries how many times, because a fix that did not hold is a different problem from
  one that has not been attempted

### Requirement: A repeating condition escalates instead of reopening forever

A check SHALL stop reopening past a declared number of recurrences and SHALL mark the issue as awaiting a
person's decision, because a condition that keeps returning is a specification or design problem. When the
writer refuses that mark — the item carries a state the profile declares settled, which is where a returned
condition lands — the check SHALL file the returned condition as a new item and SHALL NOT report the
escalation as written (issue #780).

#### Scenario: The recurrence bound is reached

- **WHEN** a condition recurs past the declared bound
- **THEN** the check stops reopening and marks the issue as awaiting a decision, recording why
- **Case**: `run#escalatesPastKRecurrences`

#### Scenario: Escalating does not authorise work

- **WHEN** an issue is escalated
- **THEN** it does not become eligible for automated work, so a repeating condition reaches a person
  rather than a machine
- **Case**: `run#escalationNeverSetsEligibility`

#### Scenario: A flapping condition does not churn

- **WHEN** a condition alternates between present and cleared faster than the consecutive count requires
- **THEN** neither a close nor a reopen happens until the count is met in one direction
- **Case**: `run#hysteresisBothDirections`

#### Scenario: A settled issue's escalation files the returned condition

- **WHEN** a condition recurs past the bound on an issue the profile declares settled, so the writer refuses
  the escalation's state write
- **THEN** the check files a new item carrying the condition's own fingerprint, reports the item it filed
  rather than an escalation, and leaves the settled issue untouched
- **Case**: `run#anEscalationOnASettledIssueFilesANewItem`

#### Scenario: A refused escalation past the row's bound fails the run

- **WHEN** a condition recurs past the bound on an issue the profile declares settled, the writer refuses the
  escalation's state write, and the row's bound on the items one run may file is already spent
- **THEN** the check files nothing, reports the condition as unrecorded, and fails the run so the tick is red
  instead of reporting an escalation or a filing that did not happen
- **Case**: `run#aRefusedEscalationPastTheBoundFailsTheRun`

#### Scenario: The filed condition is ordinary work on the next tick

- **WHEN** a condition was filed as a new item because the escalation of its settled issue was refused, and
  the next run meets the tracker carrying both items under the one fingerprint
- **THEN** the run annotates the filed item, files no second item for the same condition, and leaves the
  settled issue untouched
- **Case**: `run#theFiledConditionIsOpenWorkOnTheNextTick`

### Requirement: A check acts only on what it owns

A check SHALL be able to close, reopen or annotate only the issues carrying its own label, and an attempt
to act on any other issue SHALL be refused with a reason and change nothing.

#### Scenario: Another check's issue is refused

- **WHEN** a check attempts to close an issue that carries a different check's label
- **THEN** nothing is written and the refusal names the label it expected

#### Scenario: A person's issue is out of reach

- **WHEN** a check's selection runs
- **THEN** issues filed by a person and issues imported from the previous backlog are outside its reach

#### Scenario: No check can delete

- **WHEN** the checks' capabilities are inspected
- **THEN** none of them can delete an issue, so a mistaken or subverted check can close but cannot destroy

### Requirement: The checks run in a pipeline of their own, pinned and least-privileged

The checks SHALL run in a pipeline separate from the one that validates changes, triggered only by a
schedule and an explicit dispatch, restricted to the project's main branch by a check at run time, given the
credential its declared rows need and no more — write access to issues, and read access to pull requests for
the row that lists them — and guarded so that two runs cannot act at once.

#### Scenario: Change validation is unaffected

- **WHEN** a change is proposed or validated
- **THEN** no check runs, and the validating pipeline is unchanged, so a check cannot block or influence a
  change

#### Scenario: A dispatch from another branch cannot act

- **WHEN** the pipeline is dispatched against a branch other than the project's main branch
- **THEN** the run refuses before writing anything, because a dispatch can choose its ref

#### Scenario: The schedule fires without a person

- **WHEN** the schedule's tick arrives — in its own minute when it is punctual, and in a later one when
  GitHub fires it late — and no dispatch was made
- **THEN** the rows whose declared cadence falls in the interval the tick selects over are selected and
  measured, so a late tick still measures the rows it was scheduled for and a check keeps running while
  nobody is looking
- **Case**: `run#aDelayedTickSelectsTheRowsItWasScheduledFor`

#### Scenario: A skipped tick leaves its rows for the next tick

- **WHEN** a scheduled tick is not delivered at all and the next tick arrives hours later
- **THEN** the rows whose declared cadence fell in the interval since the previous delivered tick are
  selected and measured, so a missing tick delays a measurement instead of losing it
- **Case**: `run#aSkippedTickLeavesItsRowsForTheNextTick`

#### Scenario: The window measures a row once

- **WHEN** a tick's interval reaches back over the minutes since the previous tick
- **THEN** a row whose minute that previous tick selected is outside this tick's interval, so no row is
  measured twice for one of its cadence's minutes and its `consecutive` count is not spent on a repeat
- **Case**: `run#theWindowDoesNotSelectThePreviousTicksRow`

#### Scenario: The pipeline declares the window its ticks select over

- **WHEN** the pipeline's scheduled invocations of the runner are inspected
- **THEN** each one passes the previous tick's start time as the interval's lower bound, so the bound is
  declared rather than assumed and two consecutive ticks' intervals tile the hour
- **Case**: `workflow#theTickDeclaresItsWindow`

#### Scenario: The identity is a concrete person

- **WHEN** a check files, annotates or closes an issue
- **THEN** the issue's author is an allowlisted person rather than an anonymous pipeline identity, so the
  authorisation rule that governs every other writer governs this one too

#### Scenario: Two runs cannot race

- **WHEN** a second run starts while one is in progress
- **THEN** the second does not proceed, so two runs cannot file or close the same issue concurrently

#### Scenario: The pipeline's own changes are reviewed

- **WHEN** the pipeline definition or a check's configuration changes
- **THEN** the change requires the owner's approval, so a pipeline change is not an unreviewed act

#### Scenario: The credential's scope covers every declared row

- **WHEN** the scope the pipeline's credential is created with is inspected against the rows the registry
  declares
- **THEN** it names the permission every declared row's command needs — the issues scope for filing,
  annotating and closing, and the pull-request read scope for the row that lists pull requests — so a secret
  created as the documentation says can run every declared row
- **Case**: `sensors#theDocumentedCredentialCoversEveryDeclaredRow`

#### Scenario: A red build still runs the condition rows

- **WHEN** the pipeline runs against a record whose build did not complete successfully
- **THEN** the condition and repository rows still run, so the build's redness reaches the tracker as exactly
  one row's verdict while no row reports a failure a person would have to read as "the build was red, the
  check was fine", and the rows that read the build's own outputs are named by the other step, whose two
  lists are together exactly the registry's rows
- **Case**: `workflow#aRedRecordRunsNoRecordRow`

#### Scenario: A step selects the rows it names

- **WHEN** the pipeline runs a step that names the rows it selects
- **THEN** only those rows are candidates, and each one still runs only when its own cadence is due, so a
  later tick reaches it rather than the step running it early
- **Case**: `run#rowsSelectsSeveralRows`

#### Scenario: A row id the registry does not declare is refused

- **WHEN** a step names a row id the registry does not declare
- **THEN** the run refuses before any row runs — naming that id and the ids the registry does declare — so a
  step cannot ask for a check that does not exist and read the silence as a clear
- **Case**: `run#rowsRefusesAnUndeclaredId`

### Requirement: The issues carry the measurement history

A check's measurements SHALL be recorded on the issue as comments, and no measurement SHALL be stored in the
repository, so the issue's own timeline is the baseline a later measurement is compared against where the row's
comparison is a multiple of the previous one; a row that bounds absolutely SHALL read its bound from its own
declaration and quote no baseline. A filing SHALL carry its marker in the issue's body too, and the newest marker
an issue carries — a comment's, or a filing's dated by the issue's own creation — SHALL be the measurement the
report prints and the one a later measurement is compared against.

#### Scenario: The baseline is the previous measurement

- **WHEN** a row that compares as a multiple of its previous measurement compares a measurement against its bound
- **THEN** the earlier number it quotes is the one from the issue's own record, not a separate store
- **Case**: `run#aFilingSetsTheBaseline`

#### Scenario: Nothing is committed by a check

- **WHEN** a check's run ends
- **THEN** it has written no file into the repository, because a check is not a second committer
- **Case**: `run#noBaselineFileWritten`

#### Scenario: Growth is distinguishable from a level

- **WHEN** a measurement has a history on the issue
- **THEN** the report says whether the number is worse than the previous one, so a trend is visible without
  a stored baseline
- **Case**: `report#printsACountingLinePerRow`

#### Scenario: A trend is drawn between one condition's own markers

- **WHEN** a row's issue carries markers of more than one condition, so nothing in its body names the
  fingerprint each marker carries
- **THEN** the previous number a trend is drawn against is the same condition's earlier marker, and a condition
  with no earlier marker of its own reports no trend rather than one drawn across conditions
- **Case**: `report#aTrendIsBetweenOneCondition`

#### Scenario: A filing is a measurement of the row

- **WHEN** a row's newest event is a filing, so its marker is in the new issue's body and no comment carries one
- **THEN** the report prints that marker's verdict and number, dated by the issue's own creation, and does not
  report the row as never measured
- **Case**: `report#aFiledRowIsReported`

#### Scenario: A filing is the baseline the next measurement is compared against

- **WHEN** a row's newest marker is the one its filing wrote into the new issue's body
- **THEN** the next run quotes that marker's number as its baseline, so the comparison starts from the loudest
  event the row can produce rather than from nothing
- **Case**: `run#aFilingSetsTheBaseline`

### Requirement: A check's issues arrive classified and unauthorised

An issue filed by a check SHALL carry the kind and area its row declares, the tracker type that kind maps to in
the registry, and SHALL NOT carry the automation opt-in. A class is this project's vocabulary and a type is the
tracker account's, so the mapping is the registry's own data and no engine names either side — and every finding a
check files is where that type reaches the writer, as the tracker's own field rather than as one more label. An
issue a check files is any item its run creates, the record a green row files as much as the condition a red one
files, and each payload site carries the row's type rather than leaving the other to state it.

#### Scenario: The row's classification is used

- **WHEN** a check files an issue
- **THEN** the issue carries the kind, area and type declared in its row — the type written as the tracker's own
  field, in the same write as the labels — so no further interpretation is needed before it can be ranked or
  selected
- **Case**: `run#aFilingCarriesTheRowsType`

#### Scenario: A green row's record carries the row's type

- **WHEN** a clear finding has no condition issue to carry its measurement and the run files the row's record
- **THEN** the record carries the kind, area and type its row declares, written as the tracker's own field in the
  same write as its labels, so a record is no less classified than the condition it stands beside
- **Case**: `run#aRecordIssueCarriesTheRowsType`

#### Scenario: The class derives the type, and the row may override it

- **WHEN** a row is read for the type its issues carry
- **THEN** a `type` the row declares is answered as it stands, and otherwise the class the row declares is answered
  through the registry's `classTypes` mapping — so `bug` is `Bug` and `improvement` is `Task` in this project's
  registry, and the engine names neither a class nor a type
- **Case**: `Registry#everyRowIsComplete`

#### Scenario: A class with no type behind it is refused before any filing

- **WHEN** a registry's `classTypes` does not cover a class one of its rows declares
- **THEN** that row is reported as `row-type-unmapped`, naming the class, so a registry that would file an untyped
  item is refused before any filing rather than after one
- **Case**: `Registry#everyRowIsComplete`

#### Scenario: Filing is not authorising

- **WHEN** a check files an issue
- **THEN** the issue is not eligible for automated work until a person applies the opt-in, however clearly
  defect-shaped it is
- **Case**: `run#dispatchMatrix`

### Requirement: A row's declared input is published, checked against its producer, and read for the commit under test

Every `input` a row declares SHALL be published at that path by the pipeline that measures it, or be a path
the repository's own commit tracks; the publisher SHALL refuse a registry whose row declares neither, and the
checks' run SHALL obtain the record published for the commit it is examining — selecting no row, and reporting
no failed check, while that record does not exist yet.

#### Scenario: The producer's own manifest is the bound

- **WHEN** the publisher is asked to check the registry
- **THEN** it compares every declared input against the set of paths it publishes and the paths the commit
tracks, and passes only when each one is in one of the two

#### Scenario: A committed file is its own producer

- **WHEN** a row declares an input no pipeline writes but the commit tracks — the three package metrics read
the structure declaration, `architecture/structure.tsv`
- **THEN** the check passes, while a path the tree merely holds and no commit tracks is still refused with
  the same sentence, so a row cannot name a build output and pass on a machine that happens to have built it
- **Case**: `inputs#aTreeFileIsItsOwnProducer`

#### Scenario: An input no pipeline publishes is refused

- **WHEN** a row declares an input the publisher does not write
- **THEN** the check fails and names that row and that path, so the declaration is repaired before a
  scheduled run reports a failed check an hour later

#### Scenario: A run reads the record of the commit it examines

- **WHEN** the checks' run starts on the main branch
- **THEN** every row that declares an input finds the file published for that commit, so its verdict is the
  measurement rather than a failed check

#### Scenario: No record yet is not a failed check

- **WHEN** the record for the commit under test does not exist yet, because the build that produces it has
  not finished
- **THEN** no row is selected, nothing is written to the tracker, and the run does not report a failed
  check

#### Scenario: The record is one artifact, not a download per row

- **WHEN** the record is transferred to the checks' run
- **THEN** the rows' declared paths are restored as they are declared, so no row's command learns where its
  input came from

#### Scenario: The fetcher reports the run's conclusion

- **WHEN** the checks' run obtains the record for the commit it is examining
- **THEN** the conclusion that commit's build run ended with is reported beside the record, so the pipeline
  can tell a record a red build published from one a successful build did while the fetcher's exit contract
  — fetched, not ready, cannot tell — is unchanged
- **Case**: `inputs#reportsTheRunsConclusion`

### Requirement: A mechanical sweep closes only what its own rule states

A rule that is a function of the tracker's own fields MAY be applied by the scheduled worker instead of by a
person, and SHALL then close only what its rule names, report every group it cannot decide, and print the
candidates it refuses to act on.

#### Scenario: A duplicate group closes the younger item, and then points the survivor at it

- **WHEN** the sweep finds several waiting items carrying one fingerprint marker, and the younger one carries
  the label that authorises automated work
- **THEN** the younger item is closed through `close.sh` with a reason naming the surviving item and the
  surviving item's number as its evidence, **and then** the survivor receives a pointer comment naming the
  closed item, and nothing else is written
- **Case**: `duplicates#youngerDuplicateIsClosedWithAPointer`

#### Scenario: The older item survives

- **WHEN** the sweep picks the survivor of a duplicate group
- **THEN** it is the item with the lowest issue number, because that number is immutable while labels and
  body length are not, and the closure names it
- **Case**: `duplicates#olderItemSurvives`

#### Scenario: A duplicate that may not be closed is made visible once

- **WHEN** the younger item of a group does not carry the authorisation label, so `close.sh` would refuse
- **THEN** the sweep posts the same pointer comment on it and leaves it open, and the run's output names it
  — the authorisation is never widened to make the rule fire; and a duplicate that already carries the
  pointer's marker is not commented on again
- **Case**: `duplicates#unauthorisedDuplicateIsCommentedNotClosed`, `duplicates#aMarkedDuplicateIsNotCommentedTwice`

#### Scenario: An identifier collision is reported, never repaired

- **WHEN** two open items carry the same `nvid` marker
- **THEN** both issue numbers appear in the sweep's output and in the workflow's summary, and no write
  happens — which item legitimately carries the identifier is recorded in the migration table, not derivable
  from the tracker
- **Case**: `duplicates#collisionIsReportedAndNothingIsWritten`

#### Scenario: A candidate is printed and not acted on

- **WHEN** an item's number appears in a commit that is an ancestor of `main`
- **THEN** the sweep prints it as a candidate and closes nothing, because a cherry-picked commit names the
  same item on a branch, and a message may mention an item without delivering it
- **Case**: `duplicates#landedCandidateIsPrintedNotClosed`

#### Scenario: A clean tracker is a pass, not a failure

- **WHEN** no duplicate, no collision and no candidate exist
- **THEN** the sweep prints `nothing to do` and exits 0, and a dry run writes nothing in every case
- **Case**: `duplicates#cleanTrackerExitsZeroWithoutAWrite`

### Requirement: A source file's size is a declared check

A project's checks SHALL include a measurement of a source file's own size, so that a source file too large to
hold in one reading is a condition a check reports rather than something only a reviewer notices. The bound SHALL
be the row's, so retuning the check is one edit in the registry; the unit and the language scope are the
measurement's own, fixed by the owner's recorded decision, and a distinct path SHALL be a distinct condition, so
an item closes when that path drops under the bound. A frozen copy a change keeps as evidence SHALL NOT be a
source file.

#### Scenario: A file past the bound is one condition, per path

- **WHEN** a tracked source file of the measured languages is measured past the row's bound
- **THEN** it is reported as a violation carrying that file's line count and a fingerprint derived from its
  path, and a file inside the bound is not reported
- **Case**: `sensors#sourceSizeRow`

#### Scenario: The bound is the row's, the unit and the scope are the measurement's

- **WHEN** the measurement runs
- **THEN** the bound it applies comes from the registry row and appears nowhere in the measurement, and a file
  outside the measured languages is not a condition — so retuning the check is one edit in the registry, while a
  change of unit or scope is a change to the recorded decision the measurement's own header names
- **Case**: `sensors#sourceSizeRow`

#### Scenario: A tree inside the bound says so

- **WHEN** no tracked source file of the measured languages is past the bound and no condition is recorded
- **THEN** the row reports a clear keyed to the row's own identity (`"path":"none"`), because the runner reads a
  row that printed nothing as a failed check
- **Case**: `sensors#sourceSizeRow`

#### Scenario: A recorded condition inside the bound clears under its own path

- **WHEN** a recorded open condition's path is measured inside the bound
- **THEN** the row reports a clear naming that path and its line count, so the issue carrying the condition closes
  on the identity it holds
- **Case**: `sensors#sourceSizeRow`

#### Scenario: The change tree is not the source tree

- **WHEN** a tracked Kotlin or Java file under the change tree — a frozen copy a change kept as evidence — is
  measured past the row's bound, while a live source file is past it too
- **THEN** the frozen copy is not a condition and is not reported, the live source file is still reported as its
  own condition with its own line count, and a recorded condition naming the frozen copy clears under its own
  identity with no line count — so the row measures the tree a build compiles and an item about a file a change
  kept as evidence closes instead of staying open forever
- **Case**: `sensors#sourceSizeSkipsTheChangeTree`

### Requirement: The priority pair is re-checked on a schedule

A project's checks SHALL include a scheduled re-read of the tracker's priority invariant, and of every per-item
invariant the command that owns them reports, so that an item whose label and its own record disagree becomes a
check's verdict rather than something only a hand run sees. The measurement SHALL read that command rather than
restating a rule, identify a drift by the item and the disagreement it breaks, and name each condition by the
invariant its own code breaks.

#### Scenario: A drifted item is one condition, per item and disagreement

- **WHEN** the scheduled re-read reports an item whose band label and stored marker disagree, and another item
  whose two halves agree
- **THEN** the row reports one violation per drifted item, whose fingerprint is that item and the disagreement it
  carries, and the agreeing item is no condition at all
- **Case**: `sensors#metadataDriftRow`

#### Scenario: The measurement is the command that owns the rule

- **WHEN** the row measures the tracker
- **THEN** it reads `tools/issues/check-metadata.sh --live` and reports that command's own violations, restating
  no part of the marker grammar and no vocabulary value, so the row and a person's hand run cannot disagree
  about what a drift is — and a read that reports no item at all is the third outcome rather than a clean
  tracker
- **Case**: `sensors#metadataDriftRow`

#### Scenario: The row runs in the pipeline that writes

- **WHEN** the checks' pipeline selects the rows it runs
- **THEN** the row is selected by the step that runs for any record, because it reads the tracker and not the
  build, so a red build does not hide a drifted pair
- **Case**: `sensors#metadataDriftRow`

#### Scenario: A repaired pair clears under the identity the item holds

- **WHEN** a recorded drift's item no longer disagrees
- **THEN** the row reports a clear naming that item and that disagreement, so the issue carrying the drift
  closes on the identity it holds, while a pair that still disagrees is never reported as cleared
- **Case**: `sensors#metadataDriftClearsUnderItsOwnIdentity`

### Requirement: A row's filings in one run are bounded

One run of one row SHALL file at most the `maxFilings` its registry declares, or the count the row declares in its place, in condition items, and the conditions it did not file SHALL reach the tracker as one summary item carrying the count, the bound and each unfiled condition's identity and measurement — so a mis-fitted bound costs one item instead of one per condition it happens to hold.

#### Scenario: A row past its bound files the bound and one summary

- **WHEN** a check's command reports more conditions than its bound, none of them carrying an item already
- **THEN** the run files its bound's worth of items, one summary item names each condition it did not file with what
  that condition measured, and the run reports every condition it did not file — while a condition that already
  carries an item is annotated and spends nothing of the bound
- **Case**: `run#aRowPastItsBoundFilesItsBoundAndOneSummary`

#### Scenario: A row inside its bound files nothing extra

- **WHEN** a check reports no more conditions than its bound
- **THEN** each of them is filed as its own item and no summary is filed
- **Case**: `run#aRowUnderItsBoundFilesNoSummary`

#### Scenario: A row may declare its own bound

- **WHEN** a row declares `maxFilings`
- **THEN** that count bounds the row instead of the registry's, and a bound that is not a positive count is refused
  by name rather than read as no bound at all
- **Case**: `run#aRowDeclaresItsOwnBound`

#### Scenario: The summary clears when a run leaves nothing over

- **WHEN** a row whose conditions were left unfiled completes a run that leaves nothing over
- **THEN** its summary item is closed, naming what the run filed against the bound
- **Case**: `run#theSummaryClearsWhenTheRowIsBackUnderItsBound`

#### Scenario: A summary a person closed is not reopened

- **WHEN** a row is past its bound again and its summary item was closed as a decision not to act
- **THEN** the overflow is recorded on that item and the closure is left alone
- **Case**: `run#aSummaryClosedByAPersonIsNotReopened`

#### Scenario: A second over-bound run names its own overflow

- **WHEN** a row that already carries a summary item is past its bound again
- **THEN** the conditions this run did not file are named on that item, so the identities reaching the tracker are the ones the run measured
- **Case**: `run#aSecondOverBoundRunListsWhatItDidNotFile`

#### Scenario: A failed check clears nothing

- **WHEN** a run holds a row's summary item and one of its findings failed to determine anything
- **THEN** the summary is neither closed nor annotated, because a check that determined nothing measured no overflow either
- **Case**: `run#aFailedCheckDoesNotClearTheSummary`

### Requirement: A row's first exercise is reported, not spent

A row that carries no measurement on record SHALL NOT write to the tracker on an unattended tick: the run SHALL report the count of findings it would have filed and write no condition, record or summary item. A run a person started that asked to write SHALL record that first measurement, so the row has one from then on.

#### Scenario: The unattended tick reports a row's first exercise

- **WHEN** a scheduled tick runs a row whose issues carry no measurement marker, so the row has never measured
- **THEN** the run prints the count of findings it would have filed and writes nothing at all — no condition item, no record issue and no summary — so a new bound's blast radius is a number in the log before it is items on the tracker
- **Case**: `run#aFirstExerciseOnATickReportsInsteadOfFiling`

#### Scenario: A dispatched run records the first exercise

- **WHEN** a dispatch that asked to write runs a row whose issues carry no measurement marker
- **THEN** it files the way any settled row does, so the measurement it writes is the one every later run is compared against and the row is never left reporting its first exercise for the life of its bound
- **Case**: `run#aDispatchedFirstExerciseRecordsItsMeasurement`

### Requirement: A churn bound is above one change

A row whose score multiplies a path's size by how often it changed SHALL declare a bound above the largest file in
the tree it watches, so a path the row merely contains — changed once in the window — is not a condition, and
crossing the bound takes at least a second change. The number is the row's to refit when the tree outgrows it; the
rule is that one change is not heat.

#### Scenario: One change of a file the row watches is not a hotspot

- **WHEN** a churn row measures a path the tree holds that changed once in its window, beside a path that changed
  several times
- **THEN** only the churned path is a condition, and the row's bound is above the largest tracked file of the tree
  it watches, so no single change of a file that tree holds can cross it
- **Case**: `hotspot#theBoundIsAboveOneChangedFile`

#### Scenario: The change tree is not a watch path

- **WHEN** a path under the change tree — a change's prose or the evidence a run left, a device log past the
  row's bound — is committed beside a source file that is past the bound too
- **THEN** the path under the change tree is not a condition and reaches neither the findings nor the ranking, the
  source file is still a condition carrying its own score, and a recorded condition naming such a path clears
  under its own identity with no score invented for it — so the row watches the tree a change grows, and a run's
  own record cannot fit its bound to a pile
- **Case**: `hotspot#theChangeTreeIsNotAWatchPath`

### Requirement: A pipeline outside the build publishes its own record, and its row waits for it

A workflow the build does not run SHALL be monitored by one row and SHALL publish the record that row reads:
every run states its result and, when red, the step that broke and the command it ran, in one artifact both
the workflow and the checks' run name. The publisher SHALL pair that path with a producer and SHALL NOT write
or require it. The checks' run SHALL fetch the record for the commit under test and select the row only once a
completed run carries it.

#### Scenario: A red scan is one condition, and its identity is the step that broke

- **WHEN** the record of the commit under test carries a failed result and names the step that broke
- **THEN** the row files one condition whose identity is that job and step, so a second, unrelated failing step
  is a second item rather than a reopening of the first one's record, and the item's text names the command
  that failed
- **Case**: `sensors#aFailedScanIsItsOwnCondition`

#### Scenario: A green scan clears the condition it recorded

- **WHEN** the record of the commit under test carries a successful result and an item is open under this row's
  own recorded condition
- **THEN** the run closes that item, and a green record with nothing recorded still reports a row-level clear
  rather than printing nothing
- **Case**: `sensors#aGreenScanClearsItsCondition`

#### Scenario: The record is fetched from its own pipeline, and an unfinished one selects no row

- **WHEN** the checks' run starts on the main branch and the second workflow's run for that commit has not
  completed yet
- **THEN** the run asks that workflow for the one artifact name the workflow publishes and restores the
  declared path, so the row's command learns nothing about where its input came from — and while no completed
  run carries the record, the row is selected by no tick, nothing is written to the tracker for it, and the run
  reports no failed check, because the second pipeline's readiness is reported apart from the build record's
- **Case**: `workflow#theScanRecordIsFetchedBeforeItsRowRuns`

#### Scenario: The publisher pairs the path without writing it

- **WHEN** a row declares a path the second pipeline publishes
- **THEN** the publisher's manifest and its registry check name that path, so the declaration is not refused,
  and the build's own write neither writes the file nor fails for its absence
- **Case**: `inputs#theScanRecordIsTheScanPipelinesOwn`

#### Scenario: The workflow publishes its record for every outcome

- **WHEN** the second workflow's run ends, green or red
- **THEN** the record it writes and the artifact that carries it both run on `always()`, the artifact carries
  the path the row declares, and a run that publishes nothing is reported by the workflow's own structural
  check rather than passing as healthy
- **Case**: `sonar-workflow#theRecordIsPublishedOnEveryOutcome`, `sonar-workflow#theRecordPathIsTheUploadsOwn`

### Requirement: A row whose condition recurs by design declares its own recurrence bound

A row MAY declare its own recurrence bound, and a row whose condition returns as a matter of course SHALL declare one rather than inherit the registry's: for that row the recurrence is the cycle, not a fix that failed to hold, so escalating it hands maintenance to a person as a design problem. A declared bound SHALL be a count of at least one, refused by name otherwise. A row that declares none keeps the registry's number.

#### Scenario: A routine condition recurs past the registry's number

- **WHEN** a row that declares its own bound has its condition return past the number the registry declares
- **THEN** the item is reopened and stays a work item, and no escalation happens until the row's own bound is reached
- **Case**: `run#aRowDeclaresItsOwnRecurrenceBound`

#### Scenario: A row that declares no bound keeps the registry's

- **WHEN** a row declares no bound of its own
- **THEN** the number the registry declares decides when reopening stops
- **Case**: `run#escalatesPastKRecurrences`

#### Scenario: A declared bound is a count of at least one

- **WHEN** a row declares a bound of zero, or one that is not a count
- **THEN** the registry is refused with a reason naming that row and that field
- **Case**: `lib#aRowBoundIsACount`

### Requirement: A row that measures a pipeline reads the run's own job and step wall times

A row whose subject is the build pipeline SHALL measure the wall time of the pipeline's jobs, from a record the
checks' own fetcher publishes for the commit under test, and SHALL bound that wall time absolutely rather than as
a multiple of the previous measurement — so a step outside the build's own invocation is inside the row's
measurement, and a growth of it files a condition without waiting for a run to be worse than the run before.

#### Scenario: A step outside the build files, while the build is flat

- **WHEN** a job's steps that run the build are unchanged and a step outside that build is an hour longer, so the
  job's own wall time crosses the bound the row declares
- **THEN** the row measures the job's wall time, files one condition whose identity is that job, and its claim
  names the step that grew
- **Case**: `sensors#buildDurationCoversThePipeline`

#### Scenario: The record belongs to the run the fetcher restored

- **WHEN** the checks' fetcher restores the build record of the commit under test and is asked for the job
  timings
- **THEN** it writes every job's and every step's wall time for that run, carrying the run's identifier and the
  commit, and a fetch that did not ask for the record writes none — so the record can never answer with another
  pipeline's jobs
- **Case**: `inputs#theFetcherPublishesTheJobTimings`

### Requirement: A filing's title names the drift it reports

Where a check files an item for a condition, and one run reports several conditions of the same row, every
filing SHALL carry a title composed from that condition's own fields, so two conditions of one row are two
titles a reader can tell apart without opening either item. The title SHALL name the condition — the item and
the disagreement it carries, the file and its measurement, or the failing job and case — SHALL NOT be a
constant string shared by the row's conditions, and the condition's identity SHALL NOT change to obtain it.

#### Scenario: Two drifted items are filed under two titles

- **WHEN** a run of the priority re-read reports two items whose own record and label disagree, and files both
- **THEN** it files two conditions whose titles differ and each names its own item and disagreement, and each
  keeps the fingerprint of the item and the disagreement it carries
- **Case**: `sensors#twoDriftedItemsFileUnderTwoTitles`

#### Scenario: Two files past the size bound are filed under two titles

- **WHEN** a run of the source-size check reports two files past the row's bound, and files both
- **THEN** it files two conditions whose titles differ, each naming its own path and line count
- **Case**: `sensors#twoOversizedFilesFileUnderTwoTitles`

#### Scenario: Two failing cases are filed under two titles

- **WHEN** a red main is reported for one failing case and then for another, and the run files each
- **THEN** the two filings are two items whose titles differ, each naming the failing job and the case
- **Case**: `sensors#twoFailingCasesFileUnderTwoTitles`

#### Scenario: Two rules past the floor are filed under two titles

- **WHEN** an analysis row reports several rules at or above its floor, and one run files them
- **THEN** each item's title names the rule it finishes — the condition's own identity — so the titles are as
  many as the rules and distinct, and the count and the files stay in the claim, because an item that outlives
  a shrinking rule cannot carry the number it was filed with in its name
- **Case**: `sensors#aConditionTitleNamesItsRule`

### Requirement: The row's own read asks for its own set

Every read a check row is decided on SHALL be taken over the set the row's own label selects: the label's count plus one SHALL be the window, the same label SHALL scope the list, and a read that comes back as full as its window SHALL be refused with `issue-set-uncovered`, naming the counted set it could not cover, rather than reported as the row's set. The label SHALL remain the whole of the row's selection, so the window narrows what the read can reach and never what the row owns.

#### Scenario: A row's condition list reaches an item older than the newest page

- **WHEN** the tracker holds 401 items and the only item carrying a row's label is the oldest of them
- **THEN** the row's condition list returns that item and the fingerprint lookup over it finds the item's own record —
  cases `lib#theRowReadCoversTheWholeSet` and `lib#theRowsItemsAreNotOnlyTheNewestPage`

#### Scenario: A row's read that cannot cover its counted set is refused

- **WHEN** the row's labelled set is counted and the read comes back as full as the window it asked for
- **THEN** the read exits with the `issue-set-uncovered` refusal, names the row's own counted set rather than the
  tracker's, and returns no set — case `lib#theRowsItemsAreNotOnlyTheNewestPage`

### Requirement: A measurement may address one declared package

A registry row SHALL permit its subject to be one declaration row's package, reporting that package's extent or
its cohesion as the condition, and SHALL carry the package's `(module, package)` as the fingerprint, so the
issue names the package and closes when that package's measurement clears. A row below the file floor its
metric requires SHALL report nothing rather than a healthy verdict.

#### Scenario: The extent of one package

- **WHEN** a declared row's package holds more files than the row's bound for the required consecutive runs
- **THEN** one issue names that `(module, package)` with the measured count, and it closes when the row measures
  at or below the bound
- **Case**: `packageExtent#aPackageOverItsBoundIsOneIssue`

#### Scenario: The cohesion of one package

- **WHEN** a package's largest connected component holds more than the blob floor's share of its files
- **THEN** the issue carries that share as the measurement and the `(module, package)` as the fingerprint
- **Case**: `packageCohesion#theLargestComponentShareIsTheMeasurement`

#### Scenario: A package too small to have a share

- **WHEN** a package holds fewer files than the cohesion metric's floor
- **THEN** the metric reports no condition for it, so a three-file package cannot be a false blob
- **Case**: `packageCohesion#aRowBelowTheFileFloorReportsNothing`

### Requirement: A branch kept past its bound is a sensor row

The sensors report SHALL carry one row per branch the run keeps whose head is older than the registry's bound, SHALL
name the branch, the item its name carries and whether the tracker still holds that item open, and SHALL file one issue
per such branch. The sensor SHALL NOT delete or rewrite a branch.

#### Scenario: A kept branch past the bound is a row

- **WHEN** a branch the run keeps has a head older than the registry's bound
- **THEN** the report names the branch, its age and the item its name carries
- **AND** it files one issue for that branch
- **Case**: `sensors#aKeptBranchPastTheBoundIsARow`

#### Scenario: A branch whose patch the base carries closes its row

- **WHEN** the base now carries the branch's patch, or the branch is gone
- **THEN** the row closes without a person
- **AND** the closure names the reading that closed it
- **Case**: `sensors#aLandedBranchClosesItsRow`

#### Scenario: A branch naming no item is filed as unattributed

- **WHEN** a kept branch's name carries no item number
- **THEN** the row is filed naming that fact
- **AND** it is not skipped
- **Case**: `sensors#aBranchNamingNoItemIsFiledAsUnattributed`

### Requirement: The sensor tick's report is gated on the record and its unmeasured rows are selectable

The sensor pipeline SHALL run the report only when the commit's build record was read, so a tick whose commit has
no build artifact neither selects rows nor counts them as stale. It SHALL also run a dispatch-only step, gated on
the record, that selects every row with no measurement on record by `--unmeasured` whatever its cadence says, so
one dispatch spends the rows' first exercises.

#### Scenario: unmeasuredSelectsTheRowsWithNoRecord

- **WHEN** a dispatch selects the rows with no measurement on record by `--unmeasured`
- **THEN** every row with no measurement on record is selected whatever its cadence says, and a row that carries a
  measurement is not selected
- **Case**: `run#unmeasuredSelectsTheRowsWithNoRecord`

#### Scenario: theReportIsGatedOnTheRecord

- **WHEN** the pipeline's report step and its unmeasured-row dispatch step are read
- **THEN** both carry the record-ready gate, the report no longer runs when the record could not be read, and the
  dispatch runs only for a dispatch that asked to write
- **Case**: `workflow#theReportIsGatedOnTheRecord`

### Requirement: The cohesion graph reads declared type names, never keywords

A package's cohesion metric SHALL connect two files only when one file's text carries the other's declared
top-level type name. A declaration modifier or declaration keyword SHALL NOT be recorded as a declared type name.

#### Scenario: A declaration keyword is not a type name

- **WHEN** a package's files declare types with modifiers (`data class`, `sealed class`, `internal enum class`,
  `internal object`) and none names another file's type
- **THEN** no two files are connected and the largest connected component holds one of the four files (share
  0.250)
- **Case**: `packageCohesion#aDeclarationKeywordIsNotATypeName`

### Requirement: The shipped inventory is measured for known vulnerabilities

The SBOM the build publishes SHALL be scanned into one findings record by a workflow step, and the sensor rows
SHALL read that record rather than run a scanner themselves, so that a component with a published advisory reaches
the tracker as an item instead of shipping with every gate green. The record's absence SHALL be a named third
outcome and never a clear, and the scanner's own age SHALL be a measured row so that a stale advisory database is
an item rather than a fact nobody reads.

#### Scenario: An advisory with a remedy is an immediate condition

- **WHEN** the findings record holds an advisory with a fix, or any advisory at Critical or High, for a component
  the SBOM lists
- **THEN** the `vulnerability-immediate` row reports one condition per advisory and component, whose measurement
  is one and whose claim names the version in the build and the version that fixes it, and an advisory below that
  level is not a condition of this row
- **Case**: `sensors#theAdvisoryWithARemedyIsABug`

#### Scenario: The remainder is one condition per component

- **WHEN** the findings record holds an advisory at or above Low that the immediate level does not take
- **THEN** the `vulnerability-todo` row reports one condition per component, whose measurement is how many
  advisories that component holds and whose claim names each of them, and an advisory below Low is not a
  condition of either row
- **Case**: `sensors#theTrackedLevelIsOneItemPerPackage`

#### Scenario: No record is not a clear

- **WHEN** the findings record is missing, or is there and unreadable
- **THEN** the row reports the third outcome with the reason named (`no-vulnerability-report`,
  `unreadable-vulnerability-report`) and reports no clear, so a scan that has not run closes nothing
- **Case**: `sensors#anAbsentVulnerabilityReportIsAThirdOutcome`

#### Scenario: The scanner's age is a condition

- **WHEN** the days since the release the pinned scanner names exceed the bound the row declares
- **THEN** the `grype-currency` row reports a condition whose measurement is that count of days and whose claim
  names the pinned version, and a pin inside the bound is a clear; a pin with no release day is the third outcome
  (`row-pin-incomplete`)
- **Case**: `sensors#aPinPastItsBoundIsACondition`

#### Scenario: Every declared row is run

- **WHEN** the registry declares a row
- **THEN** a `--rows` list in `.github/workflows/sensors.yml` names it, and a list naming an id the registry does
  not declare is refused, so no row is declared and never run
- **Case**: `Registry#everyDeclaredRowIsNamedByARowsList`

#### Scenario: The scan precedes the rows that read it

- **WHEN** the sensors workflow runs
- **THEN** the SBOM is fetched with its own readiness, the scan that writes the findings record runs after that
  fetch and before the rows that read it, and those rows are gated on the same record
- **Case**: `workflow#theInventoryIsScannedBeforeItsRowsRun`
