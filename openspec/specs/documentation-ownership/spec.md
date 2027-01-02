# documentation-ownership Specification

## Purpose

The project's always-read entry document routes a reader from the kind of change they are making to the
guideline sections that own its conventions, so the conventions can be found and followed without reading
whole documents, and a route that points at a section can be checked instead of assumed.

## Requirements

### Requirement: A change is routed to the sections that own its conventions

The always-read entry document SHALL map each kind of change to the guideline sections that own its
conventions, identifying a section by its number and its heading text together. The map SHALL cover the
topics a change routinely touches, and SHALL NOT be required to enumerate every section of every
guideline.

#### Scenario: A phone UI change is routed without reading a document

- **WHEN** a change touches the phone UI
- **THEN** the entry document names the guideline sections that own phone UI conventions, and a reader
  can reach them without reading a whole guideline document

#### Scenario: A topic is owned in more than one document

- **WHEN** a kind of change is governed by conventions that live in more than one guideline
- **THEN** the route names the owning section in each document, so a reader cannot follow one and miss
  the other

#### Scenario: A heading number is ambiguous or absent

- **WHEN** a route points at a section whose number is used twice in its document, or at a section that
  carries no number at all
- **THEN** the route identifies that section by its heading text as well, so the reader lands on the
  intended section

#### Scenario: Sections outside the map stay reachable

- **WHEN** a guideline section is not named by any route
- **THEN** the map states how the complete section list of a document is obtained, and that section is
  reachable by that means

### Requirement: A route resolves to a section that exists

Every section reference a route makes SHALL resolve to a section that exists in the document it names.
A route that points at a section no longer present SHALL be reported as a defect and repaired, and SHALL
NOT be followed.

#### Scenario: The references are checked without a build or a device

- **WHEN** the route check runs
- **THEN** it resolves every section reference in the routing table against the document each reference
  names, and it requires no build, no test run, no device and no network access

#### Scenario: A dangling reference fails the check

- **WHEN** a route names a section that its document does not contain
- **THEN** the check exits non-zero and names the document and the offending reference

#### Scenario: Removing a route is detected

- **WHEN** one route row is deleted, or its section number is changed to one that does not exist in the
  document
- **THEN** the check reports a dangling or missing reference, and restoring the row makes it pass again

#### Scenario: The check is self-tested

- **WHEN** the check's self-test runs
- **THEN** it accepts a fixture route that resolves and rejects a fixture route that does not, without
  reading the project's own documents

### Requirement: The change-artifact guidance reads by section

The change-artifact guidance SHALL direct its reader to the sections that own the change's conventions
rather than to whole guideline documents. It SHALL name where the routing table lives, and SHALL NOT
instruct a reader to read every document under `guidelines/`.

#### Scenario: The served context instruction is section-scoped

- **WHEN** the project context is served while a change artifact is being written
- **THEN** it directs the reader to the sections that own the change's conventions and names where the
  routing table is documented, instead of listing whole documents as required reading

#### Scenario: The apply instruction is section-scoped

- **WHEN** the apply guidance is served
- **THEN** its verification instruction is scoped to the sections that own the conventions the change
  actually touches, and does not require verification against every guideline document

#### Scenario: The guidance survives the edit

- **WHEN** the context and the operation guidance are read back through the OpenSpec CLI
- **THEN** the context is present and both the apply and archive guidance arrays are non-empty, so no
  entry was silently dropped by a quoting change

### Requirement: A modified requirement carries the scenarios its spec still has

A change's MODIFIED block SHALL carry the requirement it modifies whole — the description and every scenario
the shipped spec still has — because that block replaces the requirement when the change archives. A block
that omits a shipped scenario SHALL be reported as an error naming the omitted scenario, and the change SHALL
stay unarchivable until the block is completed.

#### Scenario: The change set is validated by command

- **WHEN** `openspec validate --changes` runs over the open change set and a change's MODIFIED block omits a
  scenario its shipped spec still has
- **THEN** the command exits non-zero and its error names the change, the requirement and the omitted scenario
- **AND** the same command exits 0 once the omitted scenarios are restored into the block

#### Scenario: A completed block keeps the requirement whole

- **WHEN** `openspec validate <change> --type change` runs after a block has been completed from its shipped
  requirement
- **THEN** the command reports the change valid, and comparing the block against the shipped requirement names
  no shipped text that the block dropped

### Requirement: The routing cost is measured

The cost of a routed read SHALL be measured against reading the documents the route replaces, and the
measurement SHALL be recorded where the route is documented. A section that a route names SHALL cost at most
12 000 bytes and answer one question: a larger or wider section SHALL be split into lettered sub-sections under
its unchanged number, and the table SHALL route the sub-section that answers the question. The always-read entry
document SHALL cost at most 32 000 bytes. A document that a route names SHALL cost at most 32 000 bytes — the same
bound as the entry document, so no document a route names costs more than the document a session is handed before it
reads anything else — and a document past that bound is the document's own condition rather than its sections'.
document is read by section and its bound is a multiple of the section's, and a document past that bound is the
document's own condition rather than its sections'. A section, and a document, that the table does not route is not
part of the start cost and SHALL NOT be bounded by this requirement. Each bound SHALL be the bound of the check that
measures it, so retuning either one is one edit in the checks' registry, and a section's cost SHALL be the byte
count of its lines from the `## ` heading through the line before the next `## ` heading.

#### Scenario: Numbers for representative changes

- **WHEN** a routed read is documented for this project
- **THEN** the record quotes, for at least one phone-UI change, one car change and one rendering change,
  the cost of the sections the route names and the cost of the document set the route replaces

#### Scenario: An unmeasured saving is not claimed

- **WHEN** a saving from routing is stated without those measurements
- **THEN** the statement is treated as unmeasured rather than as evidence

#### Scenario: A section carrying more than one question is split

- **WHEN** a section that the routing table names costs more than 12 000 bytes, or answers more than one question
- **THEN** the document splits it into lettered sub-sections under its unchanged number, the section's own
  body becomes an index of them, and every resulting sub-section is at most 12 000 bytes
- **AND** the split is a check's condition, not a case's failure: a routed section still past the bound is the
  condition `sensors#routedSectionSizeRow` files under the identity of its document and section, and
  `routed-read#bound` is the ruler and the print the cost is read with — while the second trigger, a section
  that answers more than one question, is a judgement no case asserts
- **Case**: `routed-read#bound` — the ruler and the print: the cost of a section is the byte count of its lines
  from the `## ` heading through the line before the next `## ` heading, printed for every section of the
  document, and the case fails when a printed cost is not that count; `sensors#routedSectionSizeRow` — the
  filing: a routed section past the bound is that row's condition, carrying the document and the section, and it
  closes when the section shrinks under the bound

#### Scenario: A split section keeps its number and its citations

- **WHEN** a section is split into lettered sub-sections
- **THEN** the section's own number is still a heading of its document, every citation of that number still
  resolves, and the route check accepts the document set
- **Case**: `routed-read#numbers` — a fixture document keeps `## 1.` beside `## 1a.` and `## 1b.`, its body and
  the routing table cite all three, and the route check accepts the set; removing either the parent heading or a
  sub-section heading makes the citation that names it fail

#### Scenario: The route names the sub-section

- **WHEN** the routing table routes a document whose section has been split
- **THEN** the row names the lettered sub-section that answers the reader's question, and states what the
  sections cost
- **Case**: `routed-read#route` — every row that routes a lettered sub-section of a document must also carry the
  cost it states, so a row naming sub-sections and pricing nothing fails the case

#### Scenario: The split moves text instead of rewriting it

- **WHEN** a section is split
- **THEN** every line the split stops carrying is either a promoted heading or a line whose only change is a
  retargeted section reference, so no statement is dropped or reworded
- **Case**: none — the split's diff is a one-off judgement made when the split lands, recorded by the change that
  made it; no harness in the tree can assert it over a later tree, so this scenario names no case rather than a
  file in an archived change

#### Scenario: A routed section past the bound is a check's condition

- **WHEN** a section the routing table names costs more than the section bound
- **THEN** a declared check reports it as its own condition, carrying the section's byte count and an identity
  derived from the document and the section, without a person counting the document by hand — and the condition
  closes when that section shrinks under the bound
- **Case**: `sensors#routedSectionSizeRow`

#### Scenario: An unrouted section is not the start cost

- **WHEN** a section larger than the bound is one the routing table does not name, or a document larger than the
  bound is one no row of the table names
- **THEN** it is not a condition of the check, because a session does not read it before it works — and a routed
  section past the bound beside it still is one
- **Case**: `sensors#routedSectionSizeSkipsUnrouted`

#### Scenario: The entry document is bounded with the sections

- **WHEN** the always-read entry document costs more than its own bound
- **THEN** it is a condition of a check of its own, identified by its path, and it is not reported against the
  section bound nor a routed section against its own
- **Case**: `sensors#entryDocumentSizeRow`

#### Scenario: A routed document past the bound is its own condition

- **WHEN** a document the routing table names costs more than the document bound, while every section of it is
  under the section bound
- **THEN** a declared check reports it as the document's own condition, carrying its byte count and its path, and
  the condition closes when the document shrinks under the bound — it is not reported against the section bound
  nor against the entry document's
- **Case**: `sensors#documentSizeRow` — the row beside `routedSectionSizeRow` and `entryDocumentSizeRow`, whose
  threshold is the bound this requirement states

### Requirement: The always-read document states facts and references rules

The always-read entry document SHALL state facts — what exists, where it lives, how to run it — and SHALL
reference the document that owns a normative rule instead of stating the rule's normative text. Where it
summarises a rule, the summary SHALL be one sentence and SHALL name the owning section, and it SHALL carry
no measurement.

#### Scenario: A rule mention names its owning section

- **WHEN** the entry document mentions a rule that governs code, a process or another document
- **THEN** the mention names the owning document and section, and the normative text — its rationale, its
  refusal path and its measurement — is found in that section

#### Scenario: A rule summary carries no measurement

- **WHEN** the entry document summarises a rule in one sentence
- **THEN** that sentence contains no measured number, and the measurement is read from the owning section

#### Scenario: A fact is stated where it is used

- **WHEN** the entry document names a path, a module, a command, a log tag or a distribution fact
- **THEN** that statement remains in the entry document, because it constrains nothing and is needed before
  any other document is read

### Requirement: A rule has one normative home

A normative rule SHALL be stated in exactly one document. A document that needs the rule SHALL reference
the owning section instead of restating it. When the same rule is found in more than one document, the
owning statement SHALL survive and every other occurrence SHALL become a reference.

#### Scenario: Editing a rule touches one document

- **WHEN** a rule is changed
- **THEN** the normative text is edited in its owning document only, and every other document that mentions
  it continues to read correctly

#### Scenario: A duplicate is removed rather than synchronised

- **WHEN** two documents state the same rule
- **THEN** the owning statement is kept, the other is replaced by a reference to it, and the two are not
  maintained in parallel

#### Scenario: A rule that spans documents names one home

- **WHEN** a kind of change is governed by rules that more than one document needs to mention
- **THEN** exactly one of them states the rule normatively and the others reference it, while the routing
  table still names every section a reader must consult

### Requirement: A relocated rule keeps its statement

A rule removed from the entry document SHALL already be stated in the document that receives it. A block
whose statement exists in no other document SHALL NOT be deleted: it is kept in place and recorded as a
rule without an owner, until a document owns it.

#### Scenario: The removal is verified by finding the statement

- **WHEN** a block is removed from the entry document
- **THEN** the statement it carried is found, by search, in the owning document or in the section that
  received it, and that finding is recorded with the block

#### Scenario: The relocation count closes

- **WHEN** the entry document has been slimmed
- **THEN** the number of removed blocks equals the number of statements found in owning documents, and the
  two counts are reported together

#### Scenario: A homeless rule is filed, not dropped

- **WHEN** a block's statement is found in no other document
- **THEN** the block is not removed, and the rule is recorded for a document to own

### Requirement: A concern has one owning document

A normative rule SHALL be added to the document that owns its concern. A recurring concern that has no
owning document SHALL be given one, and the routing table SHALL name that document, so a reader reaches it
from the kind of change they are making rather than from a search.

#### Scenario: A rule is added to the document that owns its concern

- **WHEN** a new rule is written for a concern that a guideline document already owns
- **THEN** it is stated there, and every other document that mentions it references that section

#### Scenario: A recurring concern without a document gets one

- **WHEN** rules for one concern keep being added while no document owns that concern
- **THEN** a document is created for it, the concern's existing rules move into it, and the entry document
  keeps one sentence per rule plus the route

#### Scenario: A new document is reachable

- **WHEN** a guideline document is added to the repository
- **THEN** the routing table names it, the change-artifact guidance lists it, and the route check resolves
  references into it

### Requirement: The entry document is bounded by what a session needs before it reads anything else

The always-read entry document SHALL hold what a reader needs before any other document is read — the facts
that identify the system and how to run it, the routes to the rest, and one sentence per rule it must not
break. Material that a reader needs only while working inside one area SHALL live in that area's document,
however generally useful it appears.

#### Scenario: A fact needed before any other read stays

- **WHEN** a fact is needed to run the project, to name a component, or to choose which document to read
- **THEN** it is stated in the entry document

#### Scenario: A fact needed only inside one area moves

- **WHEN** a block in the entry document is useful only to a reader working inside one area — a rendering
  rule, a test-suite fact, a logging convention, a packaging step
- **THEN** that area's document states it and the entry document keeps the route

#### Scenario: Relocating keeps the entry document readable

- **WHEN** material leaves the entry document
- **THEN** a reader who follows no route still finds the system identified, the commands to run it, and one
  sentence per invariant that must not be broken

### Requirement: Every guideline document is covered by the route check

The route check SHALL resolve references against the documents the repository contains, derived at run
time rather than from a maintained list. A document added to `guidelines/` SHALL be covered without editing
the check, and a document that no route names SHALL be reported. A companion document is not a document a route
names: the check SHALL read it, resolve the anchors and the skill paths it carries, and SHALL NOT report it as
unrouted.

#### Scenario: The document set is derived

- **WHEN** the route check runs
- **THEN** it takes the documents to check from the repository's guideline directory, not from a list
  maintained inside the check

#### Scenario: A new guideline is covered without a code change

- **WHEN** a guideline document is added and the routing table references one of its sections
- **THEN** the check resolves that reference, and its document list grew with the directory

#### Scenario: An unrouted document is reported

- **WHEN** a guideline document exists that the routing table does not name
- **THEN** the check reports that document as unrouted

#### Scenario: The derivation is self-tested

- **WHEN** the check's self-test runs
- **THEN** a fixture whose extra guideline holds an unresolvable route fails, and a fixture whose extra
  guideline is named by the table passes

#### Scenario: A companion is read but not routed

- **WHEN** a companion document exists under `guidelines/` that no row of the routing table names
- **THEN** the check reads it, resolves its anchors and any skill path it carries, and reports nothing — while a
  normative document under `guidelines/` that no row names is still reported as unrouted
- **Case**: `routes#aCompanionIsReadAndNotRouted` — a fixture tree with an unrouted `*.why.md` passes and one with
  an unrouted `<Concern>.md` fails

### Requirement: A capability spec states what the capability is for

Every capability spec's `## Purpose` section SHALL be a sentence its author wrote, saying what the
capability is for. It SHALL NOT keep the sentence `openspec archive` writes for a capability it creates,
`TBD - created by archiving <change>. Update Purpose after archive.`, because that section is read from a
delta only when the capability is created: no later change can replace it, and `openspec validate <id>
--type spec` reports it as a warning while still exiting 0. A check over every `spec.md` under
`openspec/specs/`, at any depth, SHALL name every spec that still carries that sentence, and SHALL exit
non-zero while one does; when none does, it SHALL print `Every capability spec states its Purpose.` and
exit 0.

#### Scenario: The archive placeholder is reported by a check, not by a warning

- **WHEN** a capability spec's `## Purpose` is still `TBD - created by archiving …`
- **THEN** the artifact-hygiene check prints that spec's path and exits non-zero
- **AND** the case `artifact-hygiene#theArchivePlaceholderIsReported` — the step's `awk` pass over every
  `spec.md` found under `openspec/specs/`, which reads only the lines between a `## Purpose` heading and the
  next `## ` heading, so the sentence may be quoted freely in requirement prose — exercises this: on a tree
  whose Purpose is the placeholder it prints that spec's path and line, and the step fails

#### Scenario: A written Purpose passes the check

- **WHEN** every capability spec's `## Purpose` is a sentence its author wrote
- **THEN** the check prints that every capability spec states its Purpose and exits 0
- **AND** the case `artifact-hygiene#aWrittenPurposePasses` — the same pass over a repaired tree —
  exercises this: no path is printed, the step prints `Every capability spec states its Purpose.`, and it
  exits 0

#### Scenario: A capability spec nested one level deeper is reported too

- **WHEN** a capability spec below a group directory, `openspec/specs/<group>/<capability>/spec.md`, keeps
  `TBD - created by archiving …` as its `## Purpose`
- **THEN** the artifact-hygiene check prints that spec's path and exits non-zero
- **AND** the case `artifact-hygiene#aNestedCapabilitySpecIsReported` — the same `find openspec/specs -name
  spec.md` pass — exercises this: with the placeholder under
  `openspec/specs/share/location-receiving/spec.md`'s `## Purpose` it prints
  `openspec/specs/share/location-receiving/spec.md:4` and the step fails; restored, the step prints
  `Every capability spec states its Purpose.` and exits 0

### Requirement: A document that names a skill resolves to a skill that exists

A document that names a skill by its path — `.pi/skills/<name>` — SHALL name a skill the tree carries, a skill
being the directory under `.pi/skills/` that carries its `SKILL.md`. The skill set SHALL be derived from the
tree at run time, and the check that resolves the routing table's section references SHALL resolve these
paths too, so a renamed or deleted skill fails the check instead of a run. Inside a skill, a rule SHALL be
stated once and referenced elsewhere, as it is across `guidelines/`.

#### Scenario: A skill path the tree carries resolves

- **WHEN** the check runs over a tree whose documentation names `.pi/skills/<name>` and whose `.pi/skills/<name>`
  directory carries a `SKILL.md`
- **THEN** the path resolves and the check exits zero, without the check's own source naming that skill
- **Case**: `routes#aSkillTheTreeCarriesResolvesWithoutEditingTheCheck`

#### Scenario: A renamed or deleted skill is reported

- **WHEN** a document names `.pi/skills/<name>` and no directory of that name under `.pi/skills/` carries a
  `SKILL.md` — the skill was renamed, deleted, or never existed
- **THEN** the check exits non-zero and names the document and the offending path, so the reference is repaired
  at the check rather than discovered by the run that needs the skill
- **Case**: `routes#aSkillPathThatNoLongerResolvesIsReported`

#### Scenario: A directory without its contract is not a skill

- **WHEN** `.pi/skills/<name>` exists as a directory but carries no `SKILL.md`
- **THEN** the check reports the path, because a skill a document can route a reader to is one that states its
  contract
- **Case**: `routes#aSkillDirectoryWithoutItsSkillFileIsReported`

#### Scenario: A skill path is resolved as a whole name

- **WHEN** a document names `.pi/skills/<name>` and the only directory beginning with that name is a different
  skill (`<name>-extra`)
- **THEN** the check reports the path instead of accepting the longer name as a match
- **Case**: `routes#aSkillNameThatOnlyPrefixesAnExistingOneIsReported`

### Requirement: A recorded guardrail is stated in the section that owns it

A guardrail entry that a backlog record states as a rule — rather than as a pointer to a rule that already
exists — SHALL be stated in the guideline section that owns its concern, adjacent to the rest of that
section's rules and tagged with the record entry that produced it. The record's carriage marker SHALL NOT be
cleared on the strength of a cross-reference to a neighbouring rule: where an entry states a rule no section,
skill or CI step states, the owning section gains the rule and the record keeps the cross-reference.

#### Scenario: A rule stated only in the record is carried into its section

- **WHEN** the record's entries are audited against the tree and an entry states a rule that no guideline
  section, skill or CI step states
- **THEN** the guideline section that owns the concern states the rule, and the text-only probe
  `openspec/changes/archive/2026-10-21-fix-uncarried-guardrail-entries/evidence/red-probe.sh` finds its
  distinguishing token there without a build, a device or a network call, so a reader reaches it from the
  section rather than from the tracker
  (case `record-carriage#eachRecordedRuleIsStatedInItsSection`)

### Requirement: A section reference a guideline body writes is resolved

Every section reference a guideline body makes to another guideline document SHALL resolve against that
guideline, the way a reference in the routing table does: a reference that does not resolve SHALL be reported
as a defect, and a bare number its document uses twice SHALL be reported as ambiguous. The check
SHALL need no build, no test run, no device and no network access.

#### Scenario: A bare number a guideline body writes is ambiguous

- **WHEN** a guideline body writes a reference to a section whose number its document uses twice, without the
  heading text
- **THEN** the check exits non-zero, reports the reference as ambiguous, and names the file the reference is
  written in
- **Case**: `a bare duplicated number in a guideline body is reported as ambiguous`

#### Scenario: The heading text resolves a body reference

- **WHEN** the same reference carries the heading text of one of the two sections
- **THEN** the check accepts the file and counts that reference among the references it resolved
- **Case**: `a heading text in a guideline body resolves its duplicated number`

#### Scenario: A guideline body names a section its document lacks

- **WHEN** a guideline body writes a reference to a section number the document it names does not carry
- **THEN** the check exits non-zero, reports the reference as a missing section, and names the file the
  reference is written in
- **Case**: `a guideline body naming a section its document lacks is reported`

#### Scenario: A quoted reference is not a reference

- **WHEN** a guideline body quotes a bare ambiguous reference inside a fenced code block, and writes no other
  ambiguous reference
- **THEN** the check accepts the file and its count excludes the block's reference
- **Case**: `a reference inside a fenced block is not a reference`

#### Scenario: A change artifact is history and is not read

- **WHEN** an archived change and an open change artifact each carry a bare ambiguous reference, and no
  guideline body does
- **THEN** the check exits 0, its count excludes both, and neither file is rewritten
- **Case**: `a reference in a change artifact is not checked`

### Requirement: The validator's own strict rules are read before the first write

A change artifact SHALL satisfy the two rules `openspec validate --strict` enforces — a `MODIFIED` block
carries every scenario the shipped spec still has, its unchanged ones repeated verbatim, and a requirement's
body stays at most 500 characters, its scenarios excluded — and the always-read entry document SHALL name
this requirement, their owning statement, beside the gated artifact rules and the strict invocation an author
runs before an artifact is finished.

#### Scenario: An author reads both rules before writing an artifact

- **WHEN** a reader takes the validator's rules from the entry document's `OpenSpec Workflow` section
- **THEN** that section names `openspec/specs/documentation-ownership/spec.md` and this requirement as owning
  both rules
- **Case**: `probe#theEntryDocumentStatesTheValidatorStrictRules` — `evidence/probe.sh` reads the section's
  strict-rules passage and prints `FAIL` with the absent statement named, exiting 1 while one is missing
  (`evidence/red-on-head.log`, 2 of 2 cases failed on the pre-change tree; `evidence/red-on-correction.log`,
  1 of 2 while the owning name was absent; `evidence/green-after-fix.log`, 0 of 2 once both were added)

#### Scenario: The section names the command that catches them

- **WHEN** the section is read for how an artifact is checked before it is finished
- **THEN** it names `openspec validate <change> --strict` and, for the open set, `openspec validate --changes --strict`
- **Case**: `probe#theEntryDocumentNamesTheStrictValidationCommand` — the same probe's second case, which
  exits 1 while either form is missing (`evidence/revert-check.log`, the `changes` mutation removed that
  clause and left `1 of 2 cases failed`)

### Requirement: A routing row's cost is the measurement it claims

A routing row that prices a lettered sub-section SHALL state the section's measured cost, in kB of
bytes/1000 rounded to one decimal: a figure written after the reference SHALL equal that section's cost, and a
range SHALL state the cheapest and the costliest of the lettered sections the row names. A figure the row writes
as a past measurement SHALL NOT be compared. A disagreement SHALL be reported with the row, the reference and
both numbers, without a build, a device or a network.

#### Scenario: A figure beside a reference is the section's measurement

- **WHEN** a routing row states a `kB` figure after a lettered sub-section reference that is not that section's
  cost under the requirement's ruler
- **THEN** the check exits non-zero and reports the row, the reference, the stated figure and the measured one,
  and a row stating the measurement passes
- **Case**: `routed-read#figure` — over a fixture tree the check reports `0.1 kB` against a section measuring
  `1.0 kB`, and accepts the same row once it states `1.0 kB`; the project's own table must pass

#### Scenario: A range is the span of the sections the row names

- **WHEN** a routing row states a range over the lettered sub-sections it names, and that range is not the
  cheapest and the costliest of those sections
- **THEN** the check exits non-zero and reports the row and the measured span, a row stating the measured span
  passes, and a figure the row states as a past measurement is not compared
- **Case**: `routed-read#range` — over a fixture tree the check reports `1.2–2.0 kB each` for sections measuring
  `1.0–3.1 kB`, accepts `1.0–3.1 kB each`, and leaves the row's `against 23.2 kB for §1 before the split` alone

### Requirement: A guideline document carries one kind of text

A guideline document SHALL carry one kind of text: the normative rules in `<Concern>.md`, their rationale in
`<Concern>.why.md`, the procedure in `<Concern>.recipes.md`. A rule SHALL be stated in the normative document
only. Every `## §N <heading>` anchor a companion writes SHALL name a section its base document carries, and a
companion SHALL NOT carry a section number its base document does not.

#### Scenario: A rule sits in the normative layer and its rationale in the companion

- **WHEN** a rule is stated beside the measurement that proved it and the reversal that preceded it
- **THEN** the rule and its refusal path are in `<Concern>.md`, the measurement and the reversal are in
  `<Concern>.why.md` under an anchor naming the rule's section, and the procedure that exercises it is in
  `<Concern>.recipes.md`
- **Case**: `layers#aRuleIsNormativeAndItsRationaleIsACompanion` — a fixture concern whose normative document holds
  one named rule and whose `.why.md` holds the dated measurement, resolved by the route check

#### Scenario: A companion anchors to a section that exists

- **WHEN** a companion writes `## §N <heading>` and the base document carries no section numbered `N`
- **THEN** the check exits non-zero and names the companion file, the anchor and the base document, so a companion
  cannot become a document of its own
- **Case**: `layers#aCompanionAnchorThatNoSectionCarriesIsReported`

#### Scenario: A dropped section is reported in its companion

- **WHEN** a base document stops carrying a section a companion anchors to
- **THEN** the check reports that companion and anchor rather than the companion silently becoming unreachable
- **Case**: `layers#aDroppedSectionIsReportedInItsCompanion`

#### Scenario: No section number moves when a layer is cut out

- **WHEN** a concern's rationale or procedure moves into a companion
- **THEN** the set of `## ` heading numbers its normative document carries is the set it carried before, so every
  citation of one of its sections still resolves
- **Case**: none — the per-change comparison is recorded by the change that made the cut, and a change artifact
  is history the route check does not read, so nothing in the tree can assert it over a later tree; the part of
  the claim a later tree *can* assert is the split's own number retention, which `routed-read#numbers` exercises
  over a fixture that keeps its parent number and its citations

### Requirement: A rule is named

A rule SHALL be written `**Rule: <name>** <statement>.` in the normative document, and the name SHALL be unique
within that document and across `guidelines/*.md`. A document that needs the rule SHALL reference it as
`see rule <File>.md §N "<name>"` rather than restating it. A name MAY change; a reference that no longer resolves
SHALL be reported with the file that writes it, and no identifier, alias or migration table SHALL be maintained.

#### Scenario: Two documents do not own one rule name

- **WHEN** two documents under `guidelines/` each state `**Rule: <name>**`
- **THEN** the check exits non-zero and names both documents and the name, because the second statement is the
  duplicate the "one normative home" requirement forbids and no reader can find it
- **Case**: `rules#aNameTwoDocumentsStateIsReported` — the violation of "A rule has one normative home", found by a
  case instead of by a reader's memory

#### Scenario: A reference resolves to a named rule

- **WHEN** a document writes `see rule <File>.md §N "<name>"` and the section carries a rule of that name
- **THEN** the reference resolves, and the check reports it as a reference rather than as a second statement
- **Case**: `rules#aReferenceResolvesToTheNamedRule`

#### Scenario: A renamed rule leaves its references reported

- **WHEN** a rule's name changes and a reference still quotes the old name
- **THEN** the check reports the reference, its file and the names the section does carry, so a rename is a
  find-and-replace rather than a silent dangling pointer
- **Case**: `rules#aStaleRuleReferenceIsReported`

#### Scenario: A name is unique inside the document that states it

- **WHEN** one document states the same rule name in two sections
- **THEN** the check reports the name and both sections
- **Case**: `rules#aNameTwiceInOneDocumentIsReported`

#### Scenario: A rule with no name is reported

- **WHEN** a normative document states `**Rule:**` with no name, or with a name that is only whitespace
- **THEN** the check exits non-zero and names the file, the line and the token `**Rule:**`, so an empty name is
  reported instead of being skipped in silence
- **Case**: `rules#aRuleWithNoNameIsReported` — a fixture whose normative document carries `**Rule:**` is reported
  with its file and line

### Requirement: A normative document carries no rationale and no procedure

A normative document SHALL state rules and their refusal paths, and SHALL NOT carry a command's output, a
`tests=` or `failures=` tally, a timestamp, a `(measured YYYY-…)` figure, an `issue #N` reference or a `### Why …`
heading. A declared check SHALL report each such occurrence in a normative document with the file and the line that
carries it, and SHALL NOT judge prose.

#### Scenario: A measurement inside a rule is a condition

- **WHEN** a normative document carries a dated or measured figure inside a rule's body
- **THEN** a declared check files that occurrence as a condition naming the file, the line and the token, and the
  condition closes when the figure is stated in the companion instead
- **Case**: `layers#aFigureInANormativeDocumentIsACondition` — the condition is the sensor row's, and the case
  asserts the row's token, file and line over a fixture tree

#### Scenario: A rationale heading in a normative document is a condition

- **WHEN** a normative document carries a `### Why …` heading or a fenced block holding a command's output
- **THEN** the same condition reports it, so a rationale cannot re-enter the layer it left
- **Case**: `layers#aWhyHeadingInANormativeDocumentIsACondition`

#### Scenario: A rule that needs a command keeps it

- **WHEN** a rule's own statement is a command a reader must run, with no output and no measurement
- **THEN** no condition is reported, because the rule is the normative text and only the evidence that proved it is
  the companion's
- **Case**: `layers#aCommandThatIsTheRuleIsNotACondition`

### Requirement: The review's reading set is derived from the change's paths

A review's reading set SHALL be derived from the paths a change touched, through a map from a path glob to the
guideline sections and rule names that own that path's conventions. The map SHALL be a file in the tree, a glob
that matches no tracked path SHALL be reported, a rule that no glob reaches SHALL be reported, and a normative
document that no glob matches SHALL be reported. A glob over `guidelines/` SHALL name the document — with its
companion layers — or the concern family whose sections and rules its route carries, and SHALL NOT be wide enough
to match the whole corpus, because under the union a review derives, one corpus-wide glob returns every guideline
route for any guideline edit. A route whose glob sits under `guidelines/` SHALL carry the documents that glob
matches and no others. A change MAY add a section to its derived set by naming it.

#### Scenario: The reading set follows the diff

- **WHEN** a change touches paths whose globs the map names
- **THEN** the derived set lists those sections and rule names, and a review is graded against that set rather than
  against the sections the change's own artifacts name
- **Case**: `routes#theReadingSetFollowsTheDiff` — `tools/check-rule-routes.sh --diff <range>` over a fixture range
  prints the sections and rules, and a change naming fewer sections than the map derives is reported

#### Scenario: A glob that matches nothing is reported

- **WHEN** the map names a glob under which the tree holds no file
- **THEN** the check exits non-zero and names the glob, because a moved package or module otherwise orphans the
  rules a reader is told to read
- **Case**: `routes#aGlobMatchingNoTrackedPathIsReported`

#### Scenario: A rule no glob reaches is reported

- **WHEN** a named rule under `guidelines/` is reachable from no glob in the map
- **THEN** the check reports the rule and its section, so every rule has a reader before it has a violation
- **Case**: `routes#aRuleNoGlobReachesIsReported`

#### Scenario: A document no glob matches is reported

- **WHEN** a normative document under `guidelines/` is matched by no glob in the map, even though its rules are
  reached through some other path's route
- **THEN** the check exits non-zero and names the document, because an edit to that document otherwise derives
  nothing at all
- **Case**: `routes#aDocumentNoGlobNamesIsReported` — measured on the map that replaced the corpus-wide globs
  before this sentence existed: six documents (`MapCar`, `MapFollow`, `MapFrames`, `MapRoute`, `MapStyling`,
  `BacklogTooling`) matched by no glob with every one of their rules still reached

#### Scenario: A guideline route carries the documents its glob names

- **WHEN** a route's glob sits under `guidelines/` and one of its sections or rules names a document that glob does
  not match
- **THEN** the check reports the route and the document, because a document's own route is how an edit to that
  document is read
- **Case**: `routes#aGuidelineRouteCarryingAnotherDocumentIsReported` — `guidelines/Backlog.*` carried
  `BacklogTooling.md`'s nine entries while matching only `guidelines/Backlog.md`

#### Scenario: One guideline edit derives its own document

- **WHEN** a change touches one file under `guidelines/` — a normative document, or one of its companion layers
- **THEN** the derived set is that document's concern's entries and no other document's, so a one-document edit is
  never told to read the whole corpus
- **Case**: `routes#aGuidelineEditDerivesItsOwnDocument` — this tree's own map and guideline corpus are copied into
  a throwaway git tree, one edit is committed per document, and `--diff` must derive the edited document's entries
  alone for five documents (one document, one companion layer, one concern family, one `Map*` document and the
  tooling document of the backlog concern); measured on base `650028bf`: 270 entries naming 10 documents for one
  `guidelines/Logging.md` edit

#### Scenario: This tree's own map reaches every rule its guidelines state

- **WHEN** the check runs over this tree's own map and guideline corpus, rather than over a fixture's
- **THEN** it exits 0 and reports that every named rule the corpus carries is reached, because a rule a guideline
  gained and the map was never extended for is a drift about *this* tree that no fixture can hold — a fixture writes
  its map and its corpus together
- **Case**: `routes#everyRuleOfThisTreesMapReachesEveryRuleItsGuidelinesState` — ten rules were stated and reached by
  no glob before this change (two in `BacklogTooling.md`, two in `BuildGate.md`, one in `BuildNative.md`, two in
  `UICar.md`, and one each in `UI.md`, `UIPhone.md` and `UIPhoneMap.md`); its falsification is the map's own data
  (`every-stated-rule-is-in-the-map` in `tools/tests/check-rule-routes-mutations.json`), not a code mutation

### Requirement: A relocation record names the owners it cites

When a change proves that a rule it removed from the entry document is stated elsewhere, it SHALL cite each owner
as a path of its own, the way the removed block named them, and SHALL NOT cite a glob — the form a directory's
complete listing takes — in their place: a reader checks the claim by the owners it names. An archived record SHALL
NOT be inspected or rewritten, because it is history rather than a defect in the tree.

#### Scenario: An owner cited as a directory listing is reported

- **WHEN** an open change's record proves its owners with an `owner:` line whose citation is a glob — the form a
  directory's complete listing takes, as `owner: .pi/skills/*/SKILL.md` beside all 35 contracts was
- **THEN** the check exits non-zero and prints the record's file and line, so the citation is replaced by the owners
  the removed block named, one path each — a citation quoted inside a fenced block is a quotation rather than a
  citation, and the same lines under `openspec/changes/archive/` are reported by nothing, because that record is
  history rather than a defect in the tree
- **Case**: `artifact-hygiene#anOwnerCitedAsADirectoryListingIsReported` — builds the record above into an open
  change and into an archived one in a throwaway tree, and requires the checker to report the first with its file
  and line (`openspec/changes/demo/evidence/relocation.txt:2`) and to name nothing under `archive/`. On base
  `650028bf` it fails: `an owner cited as a directory listing passed (exit 0)` (tests=1 failures=1,
  `evidence/red-on-HEAD.log`)

### Requirement: The entry document names the skill a reader needs by its path

The entry document SHALL name, by its path — `.pi/skills/<name>` — the skill that files a finding as one tracker
item and the skill that turns one on-device verification into evidence, so a reader reaches each skill from the
document that names the job instead of by listing `.pi/skills/`. A path named this way SHALL be one the tree
carries, as "A document that names a skill resolves to a skill that exists" requires; this rule adds a pointer, and
no statement either skill makes moves out of the section that owns it.

#### Scenario: The loop's two ends are reachable by path

- **WHEN** a reader follows the entry document to file a finding as a tracker item, or to turn an on-device
  verification into evidence
- **THEN** the entry document names `.pi/skills/create-issue` and `.pi/skills/device-check` by their paths, and the
  route check resolves both, so a removal of either pointer fails the suite instead of a run
- **Case**: `routed-read#theEntryDocumentNamesTheLoopSkillsByPath`

### Requirement: A documented bound states the value the profile records

A guideline section that states a bound the project's profile records SHALL state the value that profile records, beside the measurement that set it, and SHALL name the key it belongs to; a value already stated in the owning section is not restated elsewhere. A check SHALL compare every such value with the profile and report it per role, and SHALL need no build, no device and no network.

#### Scenario: The table and the profile agree

- **WHEN** the check reads the profile's `LOOP_CHILD_TURNS_MAX_<ROLE>` keys and the section's table of them
- **THEN** every role's stated value equals the profile's, and the check exits 0 naming how many roles it compared
- **Case**: `values#proseMatchesTheProfile`

#### Scenario: A value the profile moved is reported

- **WHEN** the profile records a value the section's table does not state
- **THEN** the check exits non-zero and prints `LOOP-CHILD-TURNS-MAX: <role> prose <n> config <n>`, naming both
  figures
- **Case**: `values#aDriftedValueIsReported`

#### Scenario: A role the section omits is reported

- **WHEN** the profile records a `LOOP_CHILD_TURNS_MAX_<ROLE>` key the section's table has no row for
- **THEN** the check exits non-zero and names that role with `prose -` and the figure the profile records
- **Case**: `values#aRoleWithNoProseRow`

### Requirement: An open change names the issue it is for

An open change SHALL declare the item it answers in the `x-issue` field of its own `.openspec.yaml`, `none` when no
item is owed, and a tree SHALL NOT hold two open changes that name one issue. A change whose own `created:` states a
day before 2026-11-19, when the field was required, SHALL be reported rather than refused. A directory under
`openspec/changes/` that holds no file at all SHALL NOT be read as an open change.

#### Scenario: A change declares the issue it answers

- **WHEN** an open change's `.openspec.yaml` carries `x-issue: 928`
- **THEN** the artifact check reports that directory under #928, reading neither the directory name nor the
  proposal's prose
- **Case**: `artifact-hygiene#theIssueFieldIsReported`

#### Scenario: Two open changes naming one issue are refused

- **WHEN** two open change directories carry `x-issue: 928`, whether one session wrote both or two did
- **THEN** `tools/check-openspec-hygiene.sh` exits 1 and names both directories in its finding, so the collision is
  found when the second change is written rather than by the archive that leaves the first unarchivable
- **Case**: `artifact-hygiene#twoOpenChangesNamingOneIssueAreRefused`

#### Scenario: A change that names no issue is refused

- **WHEN** an open change carries neither an `x-issue` field nor a `fix-issue-<N>-` prefix in its directory name
- **THEN** the artifact check exits 1 and names the directory, and a change whose finding is owed by no tracker
  item declares `x-issue: none`, which is a declaration rather than an absence
- **Case**: `artifact-hygiene#aChangeNamingNoIssueIsRefused` — the three states in one case: the refusal, the
  declared `none` beside it, and the number a `fix-issue-898-…` name supplies for a directory written before the
  field existed

#### Scenario: A change written before the field was required is reported

- **WHEN** an open change's `.openspec.yaml` carries `created: 2026-11-14` and the change carries neither an
  `x-issue` field nor a `fix-issue-<N>-` name
- **THEN** the artifact check exits 0 and names that directory and the date it read as one written before the field
  was required, while a change created on or after 2026-11-19, and a change that states no `created:` at all, is
  still refused
- **Case**: `artifact-hygiene#aChangeWrittenBeforeTheFieldIsReported` — the era in one case: the pre-era directory
  reported, the same tree one day after the boundary refused, and a directory stating no `created:` refused because
  a change that states no era belongs to none

#### Scenario: A directory holding no file is not an open change

- **WHEN** a directory under `openspec/changes/` holds no file at all, and every other open change is healthy
- **THEN** the artifact check exits 0, names that directory in one line saying it was skipped, and counts it in
  neither the open changes nor the issue rows
- **Case**: `artifact-hygiene#anEmptyChangeDirectoryIsSkipped`

### Requirement: The project context has one owner

The `openspec/config.yaml` `context:` block SHALL be a pointer to the document that owns the project's facts, and
SHALL NOT restate them. A block that carries more than three non-empty lines, or that does not name `AGENTS.md`,
SHALL be reported by the artifact-hygiene check.

#### Scenario: A copied context block is reported

- **WHEN** `openspec/config.yaml` carries a `context:` block longer than three non-empty lines
- **THEN** `tools/check-openspec-hygiene.sh` exits 1 and its finding names the number of lines the block carries
- **AND** the case `artifact-hygiene#aContextBlockThatCopiesTheFactsIsRefused` — the checker's own `awk` pass over
  the block, which reads only the indented lines between `context:` and the next unindented key — exercises this:
  on a tree whose block is the six-line stack restatement the finding reads
  `the 'context:' block is 6 lines`, and the pass fails

#### Scenario: A block that names no owner is reported

- **WHEN** the `context:` block is within three lines but names no document
- **THEN** the artifact-hygiene check exits 1 and its finding says the block does not name `AGENTS.md`, because a
  reader of it cannot tell where the facts live
- **AND** the same case's second arm builds a three-line block that names no owner and asserts that finding

#### Scenario: A pointer passes and an absent block is not a finding

- **WHEN** the block names `AGENTS.md` in three lines or fewer, or `config.yaml` carries no `context:` block
- **THEN** the check reports nothing for it and exits 0 on that class, so a project that serves no context is not
  refused, and the case `artifact-hygiene#aWrittenPurposePasses` runs the clean tree — which carries the passing
  pointer — for exactly that reading

#### Scenario: The served context still routes by section

- **WHEN** the context is read back through
  `openspec instructions apply --change a-served-context-is-a-pointer --json | jq -r .context`
- **THEN** it names `AGENTS.md`, names that its "Documentation Map" routes a topic to a section of
  `guidelines/<concern>.md`, and lists no whole guideline document as required reading — so the shipped
  requirement "The change-artifact guidance reads by section" still holds of the block that replaces it

### Requirement: A shipped spec's requirement bound is read

Every requirement body of every shipped capability spec under `openspec/specs/`, nested capabilities included,
SHALL be held against the 500-character bound by the hygiene pass, and the number of bodies over it SHALL be
counted against a recorded baseline the tree only ever counts down from. The pass SHALL refuse a count above
that baseline and SHALL print the count beside the baseline on every run, pass or fail.

#### Scenario: An over-long requirement above the baseline is refused, one at the bound is not

- **WHEN** a capability spec carries a 501-character requirement and another carries one of exactly 500, and the
  tree already holds its baseline number of over-long requirements
- **THEN** the pass fails naming the 501-character requirement's file and its index among that file's
  requirements, does not count the 500-character one, and prints the number of over-long requirements beside the
  baseline it is read against
- **AND** the case `artifact-hygiene#theShippedSpecRequirementBoundIsRead` exercises this: a fixture whose
  requirement body is 501 characters is refused at `spec.md:0 (501 characters)`, one of exactly 500 characters
  passes with `0 (baseline 0)` printed, and a tree recording a baseline of one accepts one over-long body and
  prints `1 (baseline 1)`

### Requirement: A routing row is bounded by the sections it names

A row of the routing table SHALL cost at most 20 000 bytes, counted as the sum of the sections the row names, and
a row past that bound SHALL be a declared check's own condition, identified by the row's own first cell. The bound
SHALL be the bound of the check that measures it, so retuning it is one edit in the checks' registry. A route the
named document does not carry SHALL be named in the finding and left out of the sum, so a row's figure is a floor
rather than an estimate.

#### Scenario: A routing row past the bound is its own condition

- **WHEN** the sections one routing row names sum past the row bound while each of those sections is inside the
  section bound
- **THEN** the declared check reports the row as its own condition, carrying the summed byte count and the row as
  its identity, and names every route it left out of the sum
- **Case**: `sensors#routedRowSizeRow`

#### Scenario: A recorded row condition clears under its own identity

- **WHEN** a recorded row condition's row costs inside the bound, or the routing table names no such row any more
- **THEN** the check reports that condition clear under that row's identity, and a table with no row past the bound
  reports its own table-level clear
- **Case**: `sensors#routedRowSizeClearsWhenTheRowShrinks`

### Requirement: A scanned file carries no conflict marker

Every file the hygiene pass scans SHALL be held against the three Git conflict-marker shapes — a line beginning
`<<<<<<< `, a line of exactly seven `=`, and a line beginning `>>>>>>> `. The pass SHALL refuse a marker and SHALL
name the file and the line, because a marker line is not the artifact's content and every other check reads a
property it does not have.

#### Scenario: A conflict marker is refused with its file and line

- **WHEN** a scanned file carries a line beginning `<<<<<<< `, a line of exactly seven `=`, or a line beginning `>>>>>>> `
- **THEN** the pass fails and names the file and the line of each marker
- **Case**: `artifact-hygiene#aConflictMarkerIsRefused`
