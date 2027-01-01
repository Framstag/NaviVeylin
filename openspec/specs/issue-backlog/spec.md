# issue-backlog Specification

## Purpose

The project's issue tracker is its backlog: each finding is one issue whose labels carry what kind it is,
where it lives and what state it is in, so a reader selects a working set by query instead of reading the
backlog, and so an automated actor can only ever act on an item its owner has explicitly authorised.

## Requirements

### Requirement: One issue per distinct finding

The tooling SHALL create exactly one issue per distinct finding, and SHALL refuse to create a second
issue for a finding whose computed fingerprint already matches one, naming the issue that already exists. A
finding's required `class` and `category` SHALL each be filed as a label of its namespace, so a finding cannot
state a kind or an area the tracker does not carry, and a value the vocabulary does not hold SHALL be refused
rather than dropped.

#### Scenario: A new finding is filed

- **WHEN** a finding is submitted with its kind, its area and its claim
- **THEN** one issue exists carrying that claim, and its labels record the kind and the area
- **Case**: `create#carriesTheFindingsClassAndCategory`

#### Scenario: The required fields are labels, not decoration

- **WHEN** a finding states its kind and its area only in its `class` and `category` fields — its `labels` array
  empty or absent — or states them in both places
- **THEN** the issue is created carrying `class/<value>` and `category/<value>`, each named once, and a value
  outside the closed vocabulary is refused before any write
- **Case**: `create#carriesTheFindingsClassAndCategory`

#### Scenario: A repeated finding is refused, not duplicated

- **WHEN** a finding whose fingerprint matches an existing issue is submitted
- **THEN** no issue is created, the call reports the outcome as a duplicate rather than as a failure,
  and it names the existing issue

#### Scenario: A deliberate duplicate is possible and recorded

- **WHEN** a caller asserts that a matching fingerprint describes a genuinely different finding
- **THEN** the issue is created and the override is recorded in the output

### Requirement: Labels carry the item's kind, area, state and provenance

The tooling SHALL express an item's kind, area, lifecycle state and provenance as labels in separate
namespaces, with exactly one value per namespace where the item has that fact, and SHALL draw every value
from a closed vocabulary held by the project. On the filing path — where the item is born and there is nothing
to displace — a label set that names two values of one namespace SHALL be refused before any write, with a
reason naming both values. The finding's `class` and `category` fields are one of the routes a value arrives
through, so a field that names a different value than the item's own labels for that namespace SHALL be refused
like any other conflicting route, never resolved in silence.

#### Scenario: Each fact has its own namespace

- **WHEN** an issue is created
- **THEN** its kind, its area, its state and its provenance are each a label in a distinct namespace,
  so selecting by one fact cannot select by another

#### Scenario: A value outside the vocabulary is refused

- **WHEN** a caller supplies a value that the project's vocabulary does not contain
- **THEN** the operation is refused with a reason naming the value, and no label is created, so a typo
  cannot hide an issue from every selector

#### Scenario: A field cannot contradict the labels it duplicates

- **WHEN** a finding's `labels` array names one class (or one category) and the finding's own `class` (or
  `category`) field names another
- **THEN** the filing is refused before any issue write, with exit 2 and a reason naming both values
- **Case**: `create#refusesAClassItsLabelsContradict`

#### Scenario: A priority namespace is reserved

- **WHEN** the taxonomy is created
- **THEN** it contains a priority namespace whose values are the project's bands in a fixed range, and the
  tooling that computes a band is not the tooling that defines what a band is

#### Scenario: Provenance is distinguishable

- **WHEN** an issue was imported, filed by an automated check, or filed by a person
- **THEN** its provenance label says which, so a reader can tell an imported item from a filed one

#### Scenario: create#refusesTwoValuesOfOneNamespace

- **WHEN** a filing's merged label set names two values of one namespace — the finding's own labels carrying
  one state and `--status` naming another, or a `--label` adding a second value of any other namespace
- **THEN** the filing is refused before any issue write, with exit 2 and a reason naming both values, and an
  item whose state is named only through `--status` or only through the labels still files

### Requirement: Only an authorised actor's item may be acted on

The tooling SHALL act on an issue only when its author is on a committed allowlist and the issue carries
the project's explicit opt-in label, and SHALL refuse to run at all when the identity it is running as is
not on that allowlist. The opt-in authorises unattended **work**, so a closure that records a person's
decision not to act — the not-planned closure, which writes the settled status a retired item already
carries — SHALL NOT require it: that closure SHALL proceed when the gate's only refusal is
`missing-eligibility-label`, and every other refusal (the author allowlist, a reserved label, a missing
reason or missing evidence) SHALL still stop it. A completed closure of an item that no declared check owns
SHALL still require the opt-in, because that one asserts work which landed; a declared check's closure of its
own issue is authorised by that check's row instead, so the `--sensor` path needs no opt-in either. A
container's retirement — the closure of a container whose every sub-issue is closed, which asserts no work on
the container itself — SHALL NOT require it either: that closure SHALL proceed when the gate's only refusal is
`missing-eligibility-label` and the item is a container, and the opt-in SHALL NOT be written to make it pass.

#### Scenario: An unauthorised author is not acted on

- **WHEN** an issue whose author is not on the allowlist is considered
- **THEN** it is excluded and the exclusion names the author as the reason

#### Scenario: The opt-in is required and is not the author's decision alone

- **WHEN** an issue by an allowlisted author does not carry the opt-in label
- **THEN** it is not eligible, so filing an item and authorising work on it remain two acts

#### Scenario: The tooling cannot grant the opt-in to itself

- **WHEN** any operation of the tooling is given the opt-in label as an input
- **THEN** it is refused with a reason, so no script, check or automated pass can authorise its own work

#### Scenario: A foreign identity stops the tooling rather than narrowing it

- **WHEN** the identity the tooling runs as is not on the allowlist
- **THEN** it refuses before acting and says so, rather than reporting an empty working set

#### Scenario: A not-planned closure is a record write, not an act of work

- **WHEN** an issue by an allowlisted author carries a settled state (`status/retired`) and no opt-in label,
  and a not-planned closure of it is requested with a reason and its evidence
- **THEN** the closure proceeds — the reason and its evidence are posted and the CLI receives the `not planned`
  state reason — while the completed closure of that same item is still refused with
  `missing-eligibility-label` and posts nothing
- **Case**: `close#notPlannedNeedsNoOptIn`

#### Scenario: A container's retirement is a record write, not an act of work

- **WHEN** a container whose every sub-issue is closed carries no opt-in label, and the retirement of that
  container is requested
- **THEN** the closure proceeds — the census of its sub-issues is posted and the settled state is written —
  while the completed closure of that same item is still refused with `missing-eligibility-label` and posts
  nothing, and the opt-in is not written
- **Case**: `close#AContainerWhoseChildrenAreClosedIsClosedByTheRun`

### Requirement: Identity survives its source

An issue imported from an existing record SHALL carry a machine-readable marker naming that record's
identifier, and the tooling SHALL be able to find an issue by that identifier.

#### Scenario: A historical reference resolves

- **WHEN** a reference to an imported item's source identifier is looked up
- **THEN** exactly the one issue carrying that marker is returned

#### Scenario: A partial identifier does not match

- **WHEN** a lookup is given an identifier that is a substring of another item's identifier
- **THEN** the other item is not returned, because the match is on the marker and not on its text

#### Scenario: Re-importing is a no-op

- **WHEN** the same source record is imported again
- **THEN** no issue is created or edited, and the outcome is reported as already present

### Requirement: Closure is the only terminal state, and deletion is not offered

The tooling SHALL close an issue only together with a stated reason and the evidence for it, SHALL record
whether the closure was a completed fix or a decision not to act, and SHALL expose no operation that
deletes an issue.

#### Scenario: A closure without evidence is refused

- **WHEN** a closure is requested without a reason or without evidence
- **THEN** nothing is written and the call reports what is missing

#### Scenario: The reason is recorded before the closure

- **WHEN** a valid closure is requested
- **THEN** the reason is attached to the issue before it is closed, so the closure can be audited and
  reversed

#### Scenario: No operation deletes an issue

- **WHEN** the whole tooling surface is inspected
- **THEN** it offers no deletion, so the only record of a finding cannot be destroyed by a call

### Requirement: The tooling runs against the current project without being told

The tooling SHALL determine the project it is operating on from the working tree it is invoked in, SHALL
read every project-specific fact from a single committed profile, and SHALL NOT require a project name, a
repository or a path as an argument.

#### Scenario: Invoked from a subdirectory

- **WHEN** the tooling is invoked from anywhere inside the project's tree
- **THEN** it resolves that project's root, that project's repository and that project's profile

#### Scenario: Invoked inside a separate working tree of the project

- **WHEN** the tooling is invoked inside a linked working tree of the project
- **THEN** it uses that working tree's own profile and never the main checkout's

#### Scenario: The environment does not decide the project

- **WHEN** an environment variable names a different repository than the working tree's
- **THEN** the working tree wins, and only an explicit argument can override it

#### Scenario: Invoked outside a project

- **WHEN** the tooling is invoked where there is no project
- **THEN** it reports that and stops, rather than inventing a default

#### Scenario: A project fact lives in one place

- **WHEN** a project-specific value is needed — the repository, an allowlisted author, a vocabulary value,
  a bound
- **THEN** it is read from the project's profile, so adapting the tooling to another project is an edit to
  that file alone

### Requirement: A state transition replaces the item's state label

A call that sets an item's lifecycle state SHALL leave exactly one `status/*` label on that issue: it SHALL
remove every other value of that namespace in the same write that adds the new value, so a single call cannot
leave two states and a caller needs no second call to complete the transition.

#### Scenario: update#statusReplacesTheOldStatus

- **WHEN** a state write names an item that carries a different state
- **THEN** one issue write removes the old state label and adds the new one, and the item carries exactly one
  `status/*` label afterwards

#### Scenario: update#stateNamedAsALabelReplacesTheOldState

- **WHEN** a state is named as the namespaced label itself rather than through the state flag — the spelling a
  declared check's escalation uses — on an item that carries a different state
- **THEN** the same single write removes the state the item had and adds the new one, the other labels of the
  call are kept, and a call naming two states on that spelling is refused with a reason naming both

#### Scenario: update#statusReplacementIsIdempotent

- **WHEN** a state write names the state the item already carries as its only state
- **THEN** the item still carries exactly one `status/*` label, and the write does not both add and remove the
  same label

#### Scenario: update#statusRejectsTwoStatesInOneCall

- **WHEN** a call names the item's state twice with conflicting values, through the state flag and through a
  state-namespace label flag together
- **THEN** it is refused before any write, with a reason naming the two values, and no label on the item changes

### Requirement: A state transition reports what it replaced

A state write SHALL report the state labels it removed, including the ones it removed because they were
displaced by the new state, so a caller can see the whole transition and not only the flags it passed.

#### Scenario: update#statusReportNamesImpliedRemoval

- **WHEN** a state write displaces an existing state and the caller asks for machine-readable output
- **THEN** that output names the displaced state label among the removed labels

### Requirement: A settled record in an item's body agrees with its state label

An item whose body carries the profile's `settledRecordMarker` SHALL carry a `status/*` label whose value is one
of `roles.settledStatuses`, and a check over the tracker's per-item invariants SHALL report every item that does
not, naming the item, its state and the invariant it breaks. A project declaring no marker SHALL
check nothing, and an item without the record SHALL never be a violation — a state label alone records an
ordinary closure. The check SHALL report and SHALL NOT repair.

#### Scenario: check#aDisplacedSettledStateIsReported

- **WHEN** an item's body carries the profile's settled-record marker and its state label is a value outside
  `roles.settledStatuses`
- **THEN** the check fails, naming that item, the state it carries and the invariant it breaks, while the same
  item carrying a settled state passes and an item with no record is no violation at all
- **Case**: `check#aDisplacedSettledStateIsReported`

### Requirement: The suite's stub refuses what the real CLI refuses

The suite SHALL run the issue tooling against a stub `gh` that refuses a shape the real CLI refuses, so a
malformed invocation is red in a case instead of waiting for a person to run the client by hand. An
`gh issue edit` that carries no field to edit SHALL be refused by the stub — a non-zero exit and a message
naming the flags that would make the call legal — and SHALL NOT be recorded as a write, while a call carrying
one of those flags SHALL be recorded exactly as before.

#### Scenario: A bare `gh issue edit` is refused by the stub

- **WHEN** the stub `gh` is asked for `gh issue edit <n>` with none of `--add-label`, `--remove-label` or
  `--body-file`, with the write log enabled
- **THEN** the stub exits non-zero, prints a message naming those flags, and records nothing
- **Case**: `surface#theStubRefusesAnEditWithNoField`

#### Scenario: A legitimate edit is still recorded

- **WHEN** the stub `gh` is asked for `gh issue edit <n> --add-label <label>`
- **THEN** the call exits 0 and the invocation is recorded in the write log unchanged
- **Case**: `surface#theStubRefusesAnEditWithNoField`

### Requirement: A settled state is displaced only by a call that names the transition

A state write SHALL NOT displace a value of the profile's `roles.settledStatuses` unless the call names that
transition. A write that would displace one SHALL be refused before any issue write, with exit 3 and the reason
`status-settled` naming the settled value it would have removed, so a hold — a claim about a run's capacity —
cannot erase a claim about the item's premise. The call that names the transition SHALL perform the
replacement in the same single write, and SHALL name the settled value it removed. The two verbs whose own
purpose is that transition — a closure, which records `closeStatus`/`retiredStatus`, and a reopen, which
reverses a completed closure and carries the returning measurement — SHALL pass it. A state write that
displaces no settled value SHALL be unchanged.

#### Scenario: A routine state write does not displace a settled state

- **WHEN** a state write names an item that carries a value of the profile's `roles.settledStatuses`, and the
  call does not name the transition
- **THEN** the call is refused with exit 3 and the reason `status-settled` naming that value, and nothing
  reaches the tracker
- **Case**: `update#refusesToDisplaceASettledState`

#### Scenario: The write that names the transition lands and reports it

- **WHEN** the same write is issued with the transition named
- **THEN** one issue write adds the new state and removes the settled one, and the call names the settled value
  it removed
- **Case**: `update#refusesToDisplaceASettledState`

#### Scenario: A closure displaces one settled state for the other

- **WHEN** a closure records the settled state a decision not to act carries on an item that already carries
  the other settled value
- **THEN** the closure is not refused: one issue write adds the state it records and removes the settled value
  it displaces
- **Case**: `close#namesTheSettledStateItDisplaces`

#### Scenario: A reopen reports the settled state it removes

- **WHEN** a reopen reverses a completed closure on an item that carries a settled state
- **THEN** its report names that settled value, as a clause of the line it prints and as a field of the document
  it prints with `--json`
- **Case**: `foreign#toolchainRunsEndToEnd`

### Requirement: A closure's evidence is a claim about the base branch

The tooling SHALL refuse a completed closure whose stated evidence is a commit the base's remote-tracking branch does
not carry, reading the claim against `origin/<baseBranch>` where this tree carries that ref and against the local
branch only where it carries none, and SHALL report the base branch and what landing the item still needs instead of
closing it.

#### Scenario: A closure naming a commit the base does not carry is refused

- **WHEN** a completed closure names the commit its claim rests on (`--landed`) and `git merge-base --is-ancestor`
  does not find that commit on the base branch the profile names
- **THEN** the call exits 3 with the reason `not-on-base`, naming the ref, the base branch and the landing step the
  item needs, and nothing is written: no comment, no state, no close
- **AND** the same call naming a commit the base carries writes the closure, and a closure naming no commit is
  unchanged — the refusal is the claim, not the path
- **Case**: `close#refusesAClosureTheBaseDoesNotCarry`

#### Scenario: A closure naming a commit only the local base carries is refused

- **WHEN** a completed closure names a commit the base's remote-tracking branch does not carry while the local base
  branch does — the landing `adopt-item` makes and no push publishes
- **THEN** the call exits 3 with the reason `not-on-base`, naming the ref, `origin/<baseBranch>` and the publish or
  landing the item still needs, and nothing is written: no comment, no state, no close
- **AND** the same call naming a commit the remote carries writes the closure
- **Case**: `close#aLandingClaimTheRemoteDoesNotCarryIsRefused`

### Requirement: The tracker's own classification is a second axis

An item's issue type and its parent issue SHALL be written and read as the tracker's own fields, never as labels; a
type name the account does not declare SHALL be refused before anything is written; and an item whose type the
profile declares a container SHALL NOT be worked, because its children carry that work.

#### Scenario: An issue type and a parent reach the tracker's own fields

- **WHEN** a caller files a finding with `--type Feature --parent 88`, or retypes an existing item with
  `update.sh --type Feature`, or names `.type`/`.parent` in the finding's own JSON
- **THEN** the writer passes them to `gh` as `--type` and `--parent` — the tracker's fields, not labels — so no label
  is created, no namespace is consulted and the vocabulary gate is not entered
- **AND** a call that names neither writes neither, so every existing caller of both writers is unchanged
- **AND** a type name containing a space and a parent that is not an issue number are refused before any write
- **Case**: `create#writesTheTypeItWasGiven`

#### Scenario: An undeclared type name is refused before the item exists

- **WHEN** a caller names a type the account does not declare, or names one the account declares disabled
- **THEN** the writer refuses with `type-opaque`, names the set the account declares, and writes nothing
- **AND** the refusal does not rest on `gh`'s own, because `gh issue create --type <unknown>` files the item and
  reports the allowed set afterwards (measured 2026-11-12: issue #874 is that half-write)
- **AND** a tracker that cannot be read yields the seam's unreachable status rather than an empty list of types, so an
  outage is not read as "no such type"
- **Case**: `create#writesTheTypeItWasGiven`

#### Scenario: A container is not work

- **WHEN** an item is open, authorised and labelled like any candidate, and its issue type is the one the profile
  declares as its container
- **THEN** the pre-screen gives it the verdict `container` and names the type as the reason, before the authorisation,
  state and tier gates, and it reaches no queue
- **AND** an item of any other type in the same tree is work exactly as before
- **AND** a profile whose `roles.containerType` is empty, or that omits the key, refuses nothing on this axis — the
  verdict then belongs to the tracker's shape and not to the project's judgement
- **Case**: `prescreen#aContainerTypeIsNotWork`

### Requirement: A dependency is the tracker's own relation

An item's predecessors SHALL be the tracker's own dependency edge: the create path SHALL write it with `addBlockedBy`
from `--blocked-by` or the finding's `.blockedBy`, SHALL read every predecessor before the filing, and SHALL refuse a
predecessor the tracker does not hold, a non-numeric one, and the item's own parent. The relation SHALL NOT be carried
by a line of the item's body.

#### Scenario: A filed item's predecessor is the tracker's edge

- **WHEN** a caller files a finding with `--blocked-by 90`, or states `.blockedBy` in the finding's own JSON
- **THEN** the writer reads the predecessor's node id and writes `addBlockedBy` for the filed item, so the relation is
  the tracker's and no line of the body carries it
- **AND** the same predecessor named twice is one edge, and the filing's own result reports the predecessors it wrote
- **Case**: `create#writesTheDependencyItWasGiven`

#### Scenario: An edge that would block nothing is refused before the item exists

- **WHEN** a caller names a predecessor the tracker does not hold, a value that is not an issue number, or the item's
  own parent
- **THEN** the writer refuses with a usage error and writes nothing — no item, no edge — because an edge on an item
  nobody filed blocks nothing and a parent holds an item rather than preceding it
- **Case**: `create#writesTheDependencyItWasGiven`

#### Scenario: The profile declares the verdict a blocked candidate gets

- **WHEN** the profile's `roles.blockedVerdict` names a value, is empty, or is omitted
- **THEN** the pre-screen excludes a candidate the tracker holds blocked under that value followed by `:#N`, and an
  empty value or an omitted key blocks nothing
- **AND** the key is optional, so a profile written before it existed keeps running instead of stopping the screen
- **Case**: `prescreen#anEmptyBlockedVerdictBlocksNothing`

### Requirement: A container's child carries an issue type

An item whose parent is an issue of the profile's container type SHALL carry a non-empty issue type of its own. A child with no type SHALL be a violation the metadata pass reports, naming the child, its container and the type it lacks — because the tracker groups a container's children by type, and an untyped child does not appear under it.

#### Scenario: A typed child is consistent

- **WHEN** an item carries a parent whose type is the profile's `containerType`, and the item carries any declared type
- **THEN** the pass reports no violation for it
- **Case**: `metadata#aTypedChildIsConsistent`

#### Scenario: An untyped child is a violation

- **WHEN** such an item carries no issue type
- **THEN** the pass reports one violation naming the child, its container and the absent type, and exits 1
- **Case**: `metadata#anUntypedChildIsAViolation`

#### Scenario: A child of an ordinary issue is out of scope

- **WHEN** an item's parent is not of the container type
- **THEN** the pass reports no violation about the child's type; the census names it as an untyped item, so a plain
  parent-child between ordinary issues is not this rule's subject
- **Case**: `metadata#aChildOfAnOrdinaryIssueIsOutOfScope`

### Requirement: The type axis has a reader in every mode that sees an issue

The invariant SHALL be checked in each mode of the pass that reads individual issues, and SHALL be carried in its `--json` output under the same shape as the other invariants. A field the tracker's client cannot answer SHALL be named as unread rather than read as a clean tracker.

#### Scenario: Both per-item modes check it

- **WHEN** the pass runs over a JSON array and when it runs live
- **THEN** both modes report the same violation for the same item, and neither adds a call to the tracker
- **Case**: `metadata#bothPerItemModesCheckIt`

#### Scenario: The JSON carries the violation

- **WHEN** a run finds an untyped child and is asked for `--json`
- **THEN** the document carries the violation with the item, the container and the invariant's name, beside the other invariants' violations
- **Case**: `metadata#theJsonCarriesTheViolation`

#### Scenario: An unreadable field is named

- **WHEN** the tracker's document carries no type field at all
- **THEN** the pass prints one line saying the type axis could not be read, and does not count it as consistency
- **Case**: `metadata#anUnreadableFieldIsNamed`

### Requirement: An item without an issue type is reported

The metadata check SHALL report every open item that carries no issue type, and the report SHALL NOT set the
check's exit status: the census measures the tracker's shape, it does not refuse an item for lacking the field.

#### Scenario: The census names the untyped items

- **WHEN** the check reads a tracker, live or from a fixture, in which some items carry an issue type and others do
  not
- **THEN** every untyped open item is named with its number, and the typed ones are not
- **AND** the exit status is the one the other invariants set, so 60 legacy items do not turn the check red
- **AND** `--json` carries the same set under one field, so the acceptance number is read with `jq` and not by eye
- **Case**: `check#untypedItemIsReported`

### Requirement: The skill a filer is routed to names the type axis

Every skill a filing session leaves through SHALL name `--type` and `--parent` beside the flags it documents, so a
filing that follows the skill can carry the tracker's own classification — the issue type and the parent link are
the tracker's own axis and not labels (`guidelines/Backlog.md` §3). The four a session is routed through SHALL be
`create-issue`, `update-issue`, `file-finding` and `reshape-issue`, and the two that file a child SHALL name the
parent link beside the cause they file.

#### Scenario: A skill that loses the pointer fails the suite

- **WHEN** `.pi/skills/create-issue/SKILL.md`, `.pi/skills/update-issue/SKILL.md`,
  `.pi/skills/file-finding/SKILL.md` or `.pi/skills/reshape-issue/SKILL.md` no longer names both `--type` and
  `--parent`
- **THEN** the issue tooling's suite fails with a case naming the file, not a session discovering it while filing
- **AND** the call the two filing skills document carries both flags on the line itself, so the mention the prose
  below it makes is not what the case is satisfied by
- **AND** the case reads all four files in the tree and needs no token, so it runs in the offline suite
- **Case**: `docs#theFilingSkillsNameTheTypeAxis`

### Requirement: A reader that decides on the tracker reads the set it counted

Every issue-side reader that decides on the tracker SHALL read the set its own count reported, not a fixed window
of the newest items: it SHALL count the set it works on (`states: [OPEN, CLOSED]` for the tracker, `states: [OPEN]`
for the backlog), read at that count plus one, and refuse a read that comes back as full as the window it asked for
— `issue-set-uncovered` — rather than report a set it did not cover. A reader offered a narrowing flag SHALL keep
the refusal attached to it, so no flag value can turn a partial read into a claim about the tracker.

#### Scenario: A duplicate pair below the newest page is found and closed

- **WHEN** the tracker holds 405 items and a duplicate pair sits among the five oldest, outside the newest 400
- **THEN** `tools/issues/duplicates.sh` reports the pair, names the younger items in its JSON, and closes the
  authorisable one — case `duplicates#aDuplicateOutsideTheNewestPageIsFound`

#### Scenario: The live metadata check reads the whole tracker

- **WHEN** `tools/issues/check-metadata.sh --live` reads a tracker of 405 items in which the untyped child of a
  container is among the oldest five
- **THEN** it counts 405 issues, exits non-zero and names the child and its container — case
  `check#theLiveReadIsTheWholeSet`

#### Scenario: A read that fills its own window is refused

- **WHEN** the tracker reports a set larger than the items a read comes back with
- **THEN** the reader exits with the `issue-set-uncovered` refusal and prints no count over the set it did not
  cover — case `check#theLiveReadIsTheWholeSet` under its mutation (`evidence/red-when-mutated.log`)

LOOP-ROUTE: guidelines/BacklogTooling.md §9

### Requirement: A read of the tracker covers the set the tracker counts

Every read `tools/issues/list.sh` takes SHALL be over the set the tracker counts rather than over a constant window: the tool SHALL count the items the tracker holds, ask the list for exactly that count plus one, and refuse a read that comes back that full as `issue-set-uncovered` — naming the counted set and the read — instead of answering from it. `--limit <n>` SHALL remain the caller's explicit window, and only then is the read a page.

#### Scenario: An item older than the newest page resolves by its marker

- **WHEN** `--id <n>` names a migrated entry that sits outside the newest page of the tracker
- **THEN** the one issue carrying that marker is answered, and it is not reported as an item that does not exist
- **Case**: `list#readsTheWholeSetNotTheNewestPage`

#### Scenario: A filtered selection is drawn from the whole set

- **WHEN** a selection is asked for by a label every item of the tracker carries, on a tracker larger than the newest page
- **THEN** every item is in the selection, including the oldest one outside that page
- **Case**: `list#readsTheWholeSetNotTheNewestPage`

#### Scenario: A window a caller asks for is the window it gets

- **WHEN** the caller passes `--limit <n>`
- **THEN** the read is that window and the tool answers from it, because a window is now the caller's own word for what it wants read
- **Case**: `list#readsTheWholeSetNotTheNewestPage`

### Requirement: Comments are read only from allowlisted authors

Every read of an issue's comments SHALL discard comments whose `author.login` is absent or not on the profile's
`allowedAuthors`. The filtered thread SHALL be the only one the issue tooling, the sensor engine, the loop's
pre-screen, its auto-answer path and the work package read, so a comment by an unlisted author SHALL NOT reach a
queue, a transition or a model prompt.

#### Scenario: An unlisted comment is dropped before the queue reads it

- **WHEN** an item's last comment was written by an author outside the profile's allowlist
- **THEN** the decision and shaping queues, the answer path and the work package read the allowlisted author's
  earlier comment or none, and the unlisted text appears in no queue or package
- **Case**: `decisions#anUnlistedCommentIsIgnored`, `shaping#anUnlistedCommentIsIgnored`,
  `answer#anUnlistedCommentDoesNotChangeTheQuestion`, `prompt#anUnlistedAuthorsCommentNeverReachesThePackage`

#### Scenario: An unlisted comment cannot change a state, a branch answer or a measurement

- **WHEN** an unlisted author posts a branch answer, a parking marker, a duplicate marker or a sensor measurement
  marker
- **THEN** the pre-screen, resolver, duplicate sweep and sensor report ignore it
- **Case**: `prescreen#anUnlistedAnswerDoesNotReworkTheBranch`,
  `resolver#anUnlistedParkingMarkerIsIgnored`, `duplicates#anUnlistedDuplicateMarkerIsIgnored`,
  `report#anUnlistedCommentIsIgnored`

### Requirement: An explicit profile override layers over the project profile

When `--profile <path>` names a profile document, the tooling SHALL resolve it as a top-level override of the
working tree's `tools/tooling.json`: a key absent from the override SHALL keep the default's value, and a key
present SHALL replace the default's value whole. The resolved layered profile SHALL be what preflight, policy
checks and closure state reads see.

#### Scenario: A profile naming only the base branch keeps the default allowlist and closure state

- **WHEN** `close.sh` runs with `--profile` naming a document that carries only `baseBranch`
- **THEN** the default profile's `allowedAuthors` and `roles` still apply, so the login the default permits
  closes the item and the default closure state is recorded
- **Case**: `close#aProfileThatNamesOnlyTheBaseKeepsTheAllowlist`

#### Scenario: A profile that names allowedAuthors replaces the allowlist

- **WHEN** `close.sh` runs with `--profile` naming a document whose `allowedAuthors` omits the login
- **THEN** the preflight refuses with `author-not-allowlisted` and nothing is written to the tracker
- **Case**: `close#aProfileThatNamesOnlyTheBaseKeepsTheAllowlist`

LOOP-ROUTE: guidelines/BacklogTooling.md §10

### Requirement: A container whose every sub-issue is closed is retired by the run's own path

The tooling SHALL close a container whose every sub-issue is closed, without the project's opt-in label and
without writing one: a container is never work, so the opt-in would authorise nothing. That closure SHALL carry
the census of the container's sub-issues as its evidence, SHALL record its own reason code, and SHALL leave a
container with an open sub-issue untouched and reported.

#### Scenario: A container whose sub-issues are all closed is retired by the run

- **WHEN** a container's every sub-issue is closed and the retirement of that container is requested
- **THEN** the container is closed with the census of its sub-issues posted as its comment and no opt-in label
  written, while a container with one open sub-issue is left alone and reported, and a pass that finds the
  containers itself retires the finished ones and reports the ones it left alone
- **Case**: `close#AContainerWhoseChildrenAreClosedIsClosedByTheRun`
