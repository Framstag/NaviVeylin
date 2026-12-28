# Backlog — the concept

The project's backlog: where an item comes from, what the tracker holds about it, who may write what, how it
becomes work, and the decisions behind each of those with the alternatives they eliminated. The tooling that
keeps it honest — the declared checks, its portability, and where an agent runs — is
`guidelines/BacklogTooling.md`, which carries those sections under their own numbers.

**Read the section that owns your topic, not this whole document.** The section list is
`tools/look.sh '^## ' --path guidelines/Backlog.md`; AGENTS.md's Documentation Map routes a kind of change here.

## 1. Status, and what this document owns

**Status.** This document describes an **agreed target**, not the tree as it stands. The backlog is the issue
tracker, and the automation over it is the tooling under `tools/issues/**` plus eight skills. The target is
reached by seven changes, in order; each change's tasks include keeping this document true for its own
sections, so the document becomes a description of the tree exactly as fast as the tree moves.

The first two changes landed the tracker and the import, the third the loop and the fifth the metadata pass; this
document's fourth change, the check registry, has landed too, and so has the sixth — the portability proof.
Only the seventh, the human lane, has not. Concretely, on the tracker today: the label
taxonomy exists (`class/` · `category/` · `status/` · `source/` · `agent/` · `prio/` · `sensor/`, plus GitHub's nine
defaults), the imported backlog carries it — **137** items, every one open and none carrying `agent/eligible`,
plus **21** `status/retired` tombstones for the ids whose entry had already been removed before the migration,
so that a `§N` a live file cites still resolves — and `tools/check-todo-references.sh`, one CI step with no
token, proves exactly that on every push.

| # | change | what it lands | state |
|---|---|---|---|
| 1 | `github-issue-tooling` | the tracker surface: taxonomy, gate, identity, closure, the project profile | **applied 2026-10-17** — `tools/issues/**`, the project profile `tools/tooling.json`, four skills, an offline self-test and one CI step; the dry run over the prose backlog is recorded under the change's `evidence/`, and the tracker holds the 36 taxonomy labels and no issue |
| 2 | `migrate-todo-to-github-issues` | the live import, the prose file deleted, every instruction rewired | **applied 2026-10-17** — 137 items imported (open, none authorised) and 21 retired tombstones, `list.sh --id N` resolving a citation, `tools/check-todo-references.sh` and its CI step, every instruction rewired, the prose file deleted; the run's record is `import-evidence.md` |
| 3 | `agent-issue-loop` | the budgeted loop, its isolation, its refusals | **applied 2026-10-17** — `tools/loop/**` (the entry `run.sh`, the pre-screen, the state and its lock, the worktree and the branches, the label transitions, the report), two prompt skeletons filled from `loop.conf`, a stub `pi` and an offline self-test with one CI step; the two write paths the loop needed landed in the tooling (`update.sh --remove-label`, `close.sh --comment-only`); §7 of this document, §11 of `BacklogTooling.md` and the spec `agent-issue-loop` describe it |
| 4 | `sensor-registry-and-metric-issues` | declared checks that keep the tracker honest | **applied 2026-10-17** — `tools/sensors/**` (the registry `sensors.json`, the runner, the guards, the report, the hotspot measurement, the four metric rows and the two condition sensors), a fixture harness offline against the stub `gh` with one CI step, the three verbs the runner writes through extended (`create.sh --sensor`, `close.sh --sensor`, the new `reopen.sh`), the isolated pipeline `.github/workflows/sensors.yml` with its CODEOWNERS entry, and `labels.sh` learning the registry's labels; the host dry runs, the falsification run and the not-reproducible CI steps are recorded under the change's `report.md` |
| 5 | `issue-metadata-loop` | persisted priority and classification | **applied 2026-10-17** — `tools/issues/prioritise.sh` (the basis, the partition over every issue, the bounded run, the label+marker writer, the transition comment) and `classify.sh` (the queue of items with no kind), `check-metadata.sh` and its falsification, the `bands` section in `tools/tooling.json`, `list.sh --prio/--unranked`, the `issue-metadata` skill and the `triage-todo` rewrite; the run over the live tracker is recorded under the change's `evidence/` |
| 6 | `tooling-portability` | the proof that another project can use all of it | **applied 2026-10-18** — `tools/check-portability.sh` (the leak check, its value set read from the profile and the per-tool configs at run time) with `tools/tests/check-portability-selftest.sh` and its 21 cases, `tools/mutate.sh` with the seven revert-checks as a versioned mutation set, the two skills `portability-check` and `mutation-runner`, the synthetic project `tools/tests/fixtures/foreign-project/` on which the whole toolchain runs without an engine edit, `PORTING.md` (the recipe, its commands executed by the self-test), one `Check portability` CI step and the check's own classification line; no engine file was changed — the check is the proof, not a fix |
| 7 | `wire-sensor-inputs` | the rows' declared inputs, materialised — and the checks' schedule back on | **applied 2026-10-18** — `tools/build-inputs.sh` (the manifest, `--check` against the registry, the per-module coverage conversion, the result record that survives a red build) and `tools/fetch-build-inputs.sh` (a commit's record, exit 3 = not built yet) with their cases, selftest, eight mutations and one `Check the build inputs` CI step; `build.yml` publishes the record as one artifact, `sensors.yml` fetches it with the workflow's own read-only token and its `schedule` is restored; the host dry run is the change's `report.md` |
| 7 | `decision-queue` | the human lane — the queue, the answer path, the mid-item handover | **applied 2026-10-20** — `tools/issues/decisions.sh` (the queue, each item with the question it carries) and `tools/issues/answer.sh` (the answer verb: comment first, then `--continue`/`--device`/`--retire` through the existing writers, and `--park`, the fourth outcome added 2026-11-10, which writes no state), the worker's `LOOP-DECISION` field carried into every escalation; spec `decision-queue`; the twelve-item drain that unblocked the loop is its field test (`openspec/changes/archive/2026-10-19-decision-queue/evidence/drain.txt`) |
| 8 | `loop-queue-next-up` | a per-item override the pre-screen honours | **applied 2026-11-07** — `roles.nextUpAgent` (`agent/next-up`) read from the profile and lifted ahead of the queue's category and class keys in `tools/loop/prescreen.sh`, carried in the state's queue and the dry run, the fixture `tools/loop/tests/fixtures/scenarios/pinned/`, the cases `prescreen#aPinnedItemLeadsTheQueue` and `prescreen#aProfileWithNoPinPinsNothing`, the mutation `259.1`, and the ranking paragraph in `Backlog.recipes.md`; spec `agent-issue-loop`, requirement "A next-up label leads the queue and decides nothing else" |

**What this document owns.** The concept: the participants and the flow, what the tracker holds, the
**invariants** the mechanism must satisfy, who may write what, and the decisions with the reasons they were
taken and the alternatives they eliminated.

**What it deliberately does not own**, because a second home for a fact is how two documents drift apart:

| concern | its home |
|---|---|
| the behavioural contract, as testable conditions | `openspec/specs/issue-backlog`, `backlog-source-of-truth`, `agent-issue-loop`, `backlog-sensors`, `issue-priority`, `tooling-portability` |
| the reasoning behind one change, and the proof it owes | that change's `design.md` |
| the operational recipe — how to run a thing | `.pi/skills/*` |
| conventions of the app itself | `Design.md`, `UI.md`, `MapRendering.md`, `Build.md` — this document routes to them, it does not restate them |
| the evidence rules a session follows | `Build.md` §2 and its scope block |

The reference input for all of it is `Agentisches-Coding-NaviVeylin.md` at the repository root: the survey
of the approach, the measurements taken from this repository, and the later steps this document treats as
deferred (§13).

## 2. The participants and the flow
The participants and the flow are the procedure layer — the producers, the tracker and the three consumers, the
run's script and the prompts its phases use. The diagram, the daily metadata pass and the write boundaries it
rests on are `guidelines/Backlog.recipes.md` §2.
## 3. What the tracker holds

**Rule: one item is one issue, and everything a reader selects on is a label.** Selection is a query and never a read:

| namespace | carries | why it is separate |
|---|---|---|
| kind | a defect, a quality gap, or a capability that does not exist | it drives the order work is taken in, and it is the only fact a claim's shape is judged from |
| area | where the item lives | it replaces the hand-maintained index that drifted in the prose backlog |
| state | open, in flight, fixed, on hold, awaiting a device, unverified | the lifecycle, read at the moment of a query |
| provenance | imported, filed by a check, filed by an agent, filed by a person | a reader can tell a migrated item from a filed one |
| priority | one of a fixed set of bands, and nothing else | it must be selectable without reading the item |
| ownership | which check owns the item, when a check filed it | it is what bounds that check's reach (`BacklogTooling.md` §9) |
| authorisation | whether automated work is permitted | the one label whose absence is a refusal (§5) |

The **names of the namespaces and the shape of the item are the contract**; the values inside them are the
project's, held in one profile (`BacklogTooling.md` §10). As landed by change 1, the namespaces are `class/` (kind),
`category/` (area), `status/` (state), `source/` (provenance), `prio/` (priority band), `sensor/`
(ownership, its values declared by the check registry) and `agent/` (authorisation) — and GitHub's own
defaults are never used for logic. An item also carries, in its own body, the facts a machine needs and
a reader should not have to: the identifier it came from, the fingerprint that says what it is, how many
times it has recurred, and the basis its priority was computed over.

**Rule: priority is a stored fact with a recorded basis, not a number recomputed on every reading.** The band is
selectable; the components and the basis explain it; the value is reused while the basis is unchanged, so
ordering the whole backlog costs a query and a pass over a stable backlog interprets nothing.

**Rule: the tracker's own classification is an axis of its own, and a container is never work.** An item may carry
one of GitHub's issue types and may sit under a parent issue; neither is a label, so neither travels through the
vocabulary gate — `tools/issues/create.sh --type/--parent` and `tools/issues/update.sh --type/--parent` write them,
and a name the account does not declare is refused **before anything is filed**: both writers read the declared set
from the tracker (`issues_declared_types`) and refuse an unknown name with `type-opaque` (measured 2026-11-12: the
account exposed the three defaults `Task`, `Bug`, `Feature`, and `gh issue create --type Bogus` named them but
filed the item first — issue #874 is that half-write, closed as the probe it was; re-read 2026-11-14: the account
also declares `Epic`, which is the name `roles.containerType` uses). The value this project treats as a
container is `roles.containerType` in `tools/tooling.json`, and `tools/loop/prescreen.sh` refuses such an item as
work with the verdict `container` — its children carry that work and are selected on their own labels (case
`prescreen#aContainerTypeIsNotWork`). An EMPTY value, or a profile that omits the key, declares that no type is a
container, so the guard refuses nothing and every typed item is work as before. This axis is deliberately not the
body's `tier:` record: `tier` says whether an item is worked as a cause or as a change (§6), the issue type says
what the tracker calls it, and an item may be either tier under any type — an Epic is a container whatever the
shape of its children.

**Rule: the same screen judges the container, not only the child — and a container nothing can close is refused as**
**one.** Refusing the container and refusing each child that awaits a decision are two halves of one judgement, and a
container whose children the run cannot collect from is not work at any level: a candidate that would otherwise be
queued is refused with the verdict `epic-stalled` when every child the screen saw under its container is refused with
the decision verdict, or when this run recorded a child of it cut at a bound — and the record names the decision or
`KEY=VALUE` the container waits for (cases `prescreen#aContainerWhoseChildrenAllAwaitADecisionTakesNoSlot` and
`prescreen#aContainerCutAtABoundTakesNoFurtherSlot`, issue #938: the run of 2026-11-15T19:32:41Z spent 51.3 of its
175.0 Mtok on two containers that closed nothing, one of them on a single child a bound ended). The verdict writes
nothing to the tracker, for the reason `blocked` writes nothing: the label or the record it names is already visible
where the refusal read it. It clears itself — the decision arm on the first run whose labels say no decision stands,
the bound arm with the run that recorded the cut — and the bound arm is one slot per container per run: once this
run recorded a child of a container cut at a bound, a later screen of the same run refuses any further child of that
container, so a container with two workable children is screened as before only while no child of it has been cut
this run.

**Rule: a container's child carries a type of its own.** GitHub groups a container's sub-issues by type, so a child
that carries none does not appear under its container at all — nine children of a finished epic read as an empty epic
although `parent` and `subIssues.totalCount` were both correct (measured 2026-11-14, issue #911). Any type the account
declares satisfies the rule: what an item *is* stays the filer's judgement, so the tooling defaults none.
`tools/issues/create.sh` and `tools/issues/update.sh` refuse an untyped child of a `roles.containerType` item before
the write (`child-untyped`), and `tools/issues/create.sh` reads a named parent back after filing, repairing the link
once and failing loudly when it still does not land. `tools/issues/check-metadata.sh` is the pass that reports a child
of a `roles.containerType` item carrying no type, naming the child, its container and the type it lacks — and the
`metadata-invariant` row runs that pass once a day (`BacklogTooling.recipes.md` §9).

**Rule: an open container names at least one child, or it is reported.** A reshape that files children without
linking them leaves the parent looking like an empty container: `prescreen.sh` refuses it as work with the verdict
`container`, no issue records the missing link, and the work under it is invisible to the tracker's grouping. The same
`check-metadata.sh` pass therefore reports an open item of `roles.containerType` that no issue names as its parent
(`container-no-children`), counting children in any state; a closed container is out of the rule, and a finished
epic whose children are all closed still has a parent relation and stays silent. The row's fingerprint is
`(issue, code)`, so each empty container is one condition that closes itself when a child is linked or the container
is closed.

**The census is reported and never refused, and the number is re-taken rather than remembered.** Every open item
carrying no issue type is a *report* `tools/issues/check-metadata.sh` prints — one line per item, counted in its
summary, and the same set under its `--json` `untyped` field — and it never sets the exit status: the items a
project has not typed are the backlog's shape, and a check that stays red over them is switched off instead. A
container's child is a violation once the container is typed (§3's rule above), because there a correct link reads
as an empty container; an ordinary item without a type is only the census. `tools/issues/list.sh --untyped` is the
same set as one query, and the number is read back with the query itself:

```bash
gh issue list --state open --json number,issueType --limit 200 \
  | jq '[.[] | select(.issueType.name == null)] | length'
```

**The analysis's three rows are one area, and one rule is one item.** `sonar-reliability`,
`sonar-maintainability` and `sonar-duplication` declare `category/code-quality` with their own
`lifecycle: file+close`, and their identity is the rule a finding breaks: every finding of that rule lands in
one item instead of one item per finding, and the item closes when the rule's findings are gone
(`BacklogTooling.md` §9).

## 4. The invariants

**Rule: an invariant is stated with the observation that would falsify it.** These are the rules the mechanism must satisfy. Each names the mechanism that holds it and the observation
that would falsify it — a rule with no falsifying observation is a preference, and this document does not
carry preferences.

| # | invariant | held by | falsified when |
|---|---|---|---|
| I1 | An item is authorised for automated work only by a person, and never by the tooling, a check or the loop | the authorisation label is reserved: every write path refuses it | any write path can set it, or an escalated item becomes eligible |
| I2 | Only an allowlisted author's item is acted on, and the tooling refuses rather than narrows when the identity is wrong | the gate; a refusal before any write | an unlisted author's item is worked, or a wrong identity yields "nothing to do" |
| I3 | Duplication is impossible: one item per distinct finding | a fingerprint; a refusal that names the existing item | the same finding exists twice, or a refusal is indistinguishable from a failure |
| I4 | Deletion does not exist; closure is the only terminal state and carries evidence | no delete path anywhere; closure requires a reason and evidence | any operation can destroy the only record of a finding |
| I5 | A check cannot reverse a person's decision | only a closure recorded as a completed fix is reopened | a check reopens an item a person closed as "not to be done" |
| I6 | A failing check is not a cleared condition | three-valued outcome; only "cleared" may close | a crash, an unreachable input or an unreadable result closes an item |
| I7 | A check acts only on what it owns | ownership label checked at the write | a check closes, reopens or annotates another's item |
| I8 | Version control belongs to the script that starts a run, never to an agent | the wrapper; no phase can invoke git on its own behalf; the run's end sweeps refs only, deletes only refs the loop names, keeps a remote ref that is the head of an open pull request (`run#theRemoteSweepKeepsAnOpenPullRequest`), and judges a remote ref at the tip the remote publishes, deleting it only while it still points there | an agent creates a branch, a tree or a commit, a push happens unasked, or the sweep deletes a ref the loop did not make, one a worktree holds, one somebody's open pull request is, or one whose published tip the base does not carry |
| I9 | A reviewer never wrote what it reviews | a separate process; a write during review discards the round | a round is accepted although the tree changed during it |
| I10 | The loop verifies; it does not trust a claim | the wrapper reads the tree, the archive and the evidence itself | a claimed success closes an item with nothing committed |
| I11 | An item that cannot be finished is preserved, not thrown away | the escalation carries the root cause, the failing case and the branch | work is abandoned and only its absence is recorded |
| I12 | Exactly one writer per file, per tree, per tracker field, at a time | one lock per run; state written only between agent processes | two writers touch a file, or a bookkeeping edit lands inside another's commit |
| I13 | A project fact exists in one file | the project profile; a check that forbids it in an engine | a repository name, an author, a vocabulary value or a path appears in an engine |
| I14 | Every historical reference still resolves | identifiers in item bodies; a check over the tree | a document cites an item identifier that finds nothing |
| I15 | The mechanism can run somewhere else without a rewrite | one indirection for the agent command; the project's own gate and skills in configuration | a phase names a skill, a command or a path of its own |
| I16 | A state transition replaces the item's state: one item carries exactly one value of the state namespace | the write path reads the item and removes every displaced value in the same edit; one shared scan (`tools/issues/lib.sh`), and the case `update#statusReplacesTheOldStatus` | an item carries two `status/*` labels, or a transition leaves the old value behind — the loop's own matrix case names the displaced label, so a verdict that only adds one fails there |
| I17 | An unreachable tracker is not an answer: a transport failure yields no verdict about an item, its author or a decision | one seam (`tools/issues/lib.sh`, `issues_login`) every `gh` call goes through, and a status of its own — `75` — that no path reads as allow, as refuse or as cleared; the guard's identity step and `policy.sh preflight` both branch on it | an outage is recorded as `author-not-allowlisted`, as "nothing to do", or as a cleared condition |
| I18 | A settled state is a claim about the item's premise, and a routine write does not remove it: a hold says something about a run's capacity, and the second claim SHALL NOT erase the first | the write path reads the profile's `roles.settledStatuses` and refuses a displacement that names no transition (exit 3, `status-settled`) — `update.sh --displace-settled` names it, and the three verbs whose purpose the transition is, a closure, a reopen and the loop's own `close` verdict (`tools/loop/labels.sh`), pass it; cases `update#refusesToDisplaceASettledState`, `labels#closeNamesTheSettledTransition` | a verdict's hold or a resolver's park removes `status/fixed-by` or `status/retired`, or a call that displaces a settled state and says so is refused instead of landing |
| I19 | A settled fix is a claim about the base branch, not about a branch: a completed closure SHALL name the commit its claim rests on and SHALL be refused unless the base branch carries it | `close.sh --landed` reads the commit against the profile's `baseBranch` (`git merge-base --is-ancestor`) before the first write, and the loop asks the same question before its own `status/fixed-by` write (`loop_landed_on_base`, `tools/loop/labels.sh`); cases `close#refusesAClosureTheBaseDoesNotCarry`, `labels#closeRefusesACommitTheBaseDoesNotCarry`; mutations `tools/issues/tests/close-mutations.json` A1.6, `tools/loop/tests/loop-mutations.sh` 99.1 | an item reads `status/fixed-by` while its commit is only on a branch the base never received, or a closure naming a commit the base carries is refused |
| I20 | An item is one window: the reads its whole work takes are a fact the item records, and an item past the window is sliced before it is worked | the cost clause `- **Reads**: <n>` and the pre-screen's refusal `too-wide: it needs N reads against a window of M` — one number, `LOOP_ITEM_READS_MAX`, that a person slicing by hand and the screen refusing by rule both read; an item recording no figure is worked and named `unpriced`, never refused for the absence (`prescreen#anItemOverTheReadsWindowIsRefused`, `#anUnpricedItemIsWorkedAndNamed`, `#theReadsWindowIsTheProfilesOwn`) | an item past the window is worked anyway, a person and the screen read two different numbers, or an item with no figure is refused |

## 5. Who may write what

The rules under this number are split into lettered sub-sections: §5a is the decision queue's rules, §5b the
questions a block and a skip ask, §5c the queue's reader and the answer's shape, and §5d the shaping inbox.

A label is a projection of the record, not the record itself. The loop writes an item's state to its own
record before it writes the tracker's label and derives the label from the record, so a crash between the
two writes leaves a record naming a state the tracker does not show — a disagreement the next run repairs —
rather than a label claiming work the record never knew about. A label that disagrees with the record is
reconciled at run start and on every transition, through the issue tooling's own write path, and
reconciliation touches only the labels the loop writes as state: the in-progress, decision, device and
hold labels. Every other label on the item, the authorisation among them, is a person's to write and is
never added or removed by reconciliation.

The single table that answers most of the questions about this mechanism. **A writer that does not appear
in a row does not write that thing.**

**The queue's rank has three keys, in order.** The item's priority band, read from the profile's `bands.edges`,
sorts first; the profile's category ladder (`firstCategories`, its leading classes and mixing interval) and class
order (`workedClasses`) break ties inside a band; the issue number is last. An item carrying no band sorts after the
scored items and records `band: null`, and the `roles.nextUpAgent` pin still lifts an item above every band.

| | a person | a declared check | the metadata pass | the agent loop | the resolver | an agent process |
|---|---|---|---|---|---|---|
| file an item | yes | yes | no | no | no | no |
| classify (kind, area) | yes | its row declares them | yes | no | no | proposes only |
| set priority | yes | no | yes | no | no | proposes only |
| authorise automated work | **yes, and only here** | **no** | **no** | **no** | **no** | **no** |
| repair a citation in an item's body | yes | no | no | no | **yes** — the citation token only; an item nothing accounts for is reported, never parked (#281) | no |
| comment a measurement | yes | yes | yes | yes | yes (one per item per run) | no |
| close | yes | only its own items, only when cleared | no | after a passing review, with evidence | **no** | no |
| reopen | yes | only its own items | no | no | no | no |
| commit, branch, push | yes | never | never | the wrapper | never | never |
| decide a design question | **yes, and only here** | no | no | no | no | proposes only |
| write the run's state | no | no | no | the wrapper, between processes | no | no |

Two consequences worth stating plainly, because both were load-bearing decisions:

- **The tracker credential is never in an agent's reach.** The loop's script owns every write, and an agent
  process receives a prepared package instead. That is what lets an agent run in an isolated environment
  later without a new security design (`BacklogTooling.md` §11).
- **The authorisation label is the only key to unattended work.** Everything else about an item may be
  machine-set; that one may not. Filing is not authorising. Change 1 landed this as a **reservation** rather
  than a convention: the label is listed in the profile's `reservedLabels`, every write path refuses it in
  any input (exit 3, `label-reserved`), the tooling ships no authorise command, and the self-test drives all
  three write paths plus the other label flags to prove no route sets it. The import is also asserted to
  arrive with 0 eligible items.

## 5a. The decision queue's rules

Nine rules keep the decision queue answerable, because it is a query over one label and the run's ceiling counts
the *candidates* in it — the items that carry both the decision label and the loop's opt-in, so a decision parked
by removing `agent/eligible` (the owner's "not yet") never spends a slot that stops work on the ones they can
answer (#745) (`tools/issues/decisions.sh`, `LOOP_MAX_DECISIONS_DEFAULT`):

- **Rule: an answer reaches the next worker's package.** The answer is a comment, and the item's body still states
  the question it settled — so nothing but the package can carry it: the run asks the tracker for the item's
  comments and the package renders the last recorded decision beside the question it answered (`<<<ITEM_DECISION`,
  `recorded: none` when there is none), and `answer.sh` writes that question into the answer with an
  `<!-- answers: … -->` marker. The question is the escalation's `**The decision:**` line, never the verdict word
  (`needs-decision`) that opens its comment, and the queue reads it the same way (`tools/issues/lib.sh`,
  `ISSUES_QUESTION_JQ`). Without the package carrying the answer a fresh worker re-derives the same fork with a
  fresh option list, and the recorded `Decision: 2` silently means a different option. A worker that reads a
  recorded decision treats it as settled and says what it leaves open when it has to ask again.
- **Rule: a closure leaves no decision label behind.** An item that carries the label and is closed would stay in
  the queue for ever and keep spending a decision slot; `tools/issues/close.sh` takes the label off in the same
  write that records the settled state, for every path that closes — the run, a person, a declared check.
- **Rule: a park writes its answer and moves no label.** A person who decides that the item must wait has made a
  decision, not left one open — and that is a *park answer*, which is not the state §5's preamble calls "a decision
  parked by removing `agent/eligible`": that one records nothing on the item, while a park answer is written on it
  and moves no label — so `tools/issues/answer.sh --park` writes the answer the other outcomes write — with
  the `<!-- answers: … -->` marker binding it to the question — and performs no transition: the item keeps the
  decision label, stays answerable and stays in the queue, which prints `parked: <the decision's first clause>` where
  the question stood (`tools/issues/decisions.sh`). A park that moved a label would spoil the queue either way: the
  item would leave it carrying an unanswered question, or it would stay and print `Decision: …` where a reader looks
  for a fork, which is the shape #196 and #243 removed (issue #845). It spends a decision slot exactly as it did
  before the answer: the ceiling counts the items that carry the label *and* the loop's opt-in, and a park removes
  neither — `agent/eligible` is the owner's label, not the answer verb's.
- **Rule: a park is recognised by its own mark, and the answer's shape is no evidence.** The shape an answer is made of
  has one home — `ISSUES_ANSWER_PREFIX` and `ISSUES_ANSWER_MARKER` in `tools/issues/lib.sh` — and every writer reads
  it there, the filing path included, because it says what a comment is and never who wrote it: a tier-B filing
  records its answered forks in exactly that shape, and the decision label can reach such an item afterwards. So
  `tools/issues/answer.sh --park` writes the line `ISSUES_PARK_MARKER` (`<!-- park -->`) into the same comment, and the
  queue's `ISSUES_PARKED_JQ` answers `parked: …` only for a statement that carries it; an answer without the mark
  prints the question its own marker binds (`ISSUES_ANSWER_BOUND_JQ`), because the fork that answer names is still open
  (issue #859; cases `decisions#aParkedItemIsListedAsParked`, `decisions#anAnsweredCreationIsNotAParkedItem` and
  `create#theAnswerShapeIsWrittenFromTheConstants`).
- **Rule: a filing's questions are objects, and a count of them is not the guard.** The `questions` array a tier-B
  finding carries is what the worker is handed as `recorded:`, so `tools/issues/create.sh` reads every entry as an
  object holding `.question` and its `.decision`: an entry of any other type is refused by name (`question-shape`,
  exit 3, naming the entries), and the `decision-missing` refusal counts **answered object entries** rather than the
  array's length. Both halves are the same defect in two places — a plain string passes a length count, and
  `.decision` on a string is a jq error rather than an empty value — so a count over the array alone files the item
  with `0 recorded decision(s)` and exits 0 while the answers are gone, as it did five times on 2026-12-16/17
  (issues #1393, #1401, #1402, #1403, #1426; issue #1427, case `create#aTierBWithStringQuestionsIsRefused`).
- **Rule: a retirement is derived from the archive and the last tally it carries, and from nothing else.** An item
  that names a landed change is closed by its record, not by a person typing the outcome again: when the body carries
  `<!-- change: <name> -->`, the archive holds exactly one `*-<name>` directory for that name, and the last
  `LOOP-GATE:` tally under that directory's `evidence/` is green, `tools/issues/answer.sh --derive` closes the item as
  retired on that evidence directory as its proof — so neither `--retire` nor `--evidence` is typed — and writes the
  `<!-- retire -->` mark with the verdicts it was reached by. The last tally is the last line beginning
  `LOOP-GATE: tests=` in the file whose *name* sorts last: a checkout does not preserve modification time, so name
  order is the one order two readers of the same archive agree on, and a sentence that quotes a tally is not one.
  Green means the three counts are numbers and failures and errors are both zero — the literal placeholder
  `tests=<n> failures=<n> errors=<n>`, which 30 of the archive's 638 tallies carried on 2026-12-05, records no
  measurement and is not green. It reads the record's name, the archive directory that name points at and that
  directory's evidence, and it reads nothing else: not `tasks.md`, not `verification.md`, neither the spec deltas nor
  the design, because those state what was planned and what a person says was verified, while the tally is what a run
  measured. No name, no directory, a name the archive holds twice, no evidence directory, no tally, a tally file it
  could not read, a red tally (named by the refusal, with the line) and the placeholder all leave the item alone and
  write nothing (issue #1210; cases `answer#deriveRetiresTheArchivedGreenChange` and
  `answer#deriveRefusesATallyThatIsNotGreen`).
- **Rule: a continue is derived from the record's blocker and its absence in the tree, and from nothing else.** The
  absence that proves the item's condition is over is the absence of the one token the body record names as
  `<!-- blocker: <token> -->`, not the absence of any path its prose mentions: `tools/issues/answer.sh --derive`
  asks `issues_citation_class` about that one token, and when the verdict is `absent` it resumes the item —
  clearing the decision label and returning it to the open status, exactly the transition a typed `--continue`
  performs — and writes the `<!-- continue -->` mark with the verdicts it was reached by. The classifier is the one
  `issues_stale_citations_of` already asks, so the predicate and the stale-citation repair cannot disagree about a
  file; `exact`, `suffix` and `submodule` are the token still resolving, `generated` is an artefact a run produces
  so its absence proves nothing, and `not-a-path` is not a citation at all, so each refuses and names what it met.
  The prose is never scanned, because an absent citation has several legitimate causes the class vocabulary cannot
  tell apart — a path the change itself creates, a deleted path the body says was deleted, a run's own artefact —
  and the parking built on it had to be removed (#281; measured 2026-10-24: of the 35 items carrying the parking
  comment, 18 had no stale citation left at all). No marker, a malformed marker, a token the classifier answers
  nothing for and a failed tracker read all leave the item alone and write nothing (issue #1211; cases
  `answer#deriveContinuesWhenTheBlockerIsGone` and `answer#deriveRefusesAnAbsentPathTheProseMentions`).

## 5b. The questions a block and a skip ask

- **Rule: a block asks its own question.** A block carries the question the run actually holds: the reviewer's
  `LOOP-DECISION` when its report carries one, and the worker's otherwise — the worker is required to write one for a
  blocked verdict (`prompts/worker.md`), and a run that held it and asked the owner something else was the defect
  measured on #894 (2026-11-17): three options and a recommendation sat in the child's evidence directory while the
  item asked "retry the item, or abandon it". Only when neither report carries a question does the run state the one
  two-way choice a block leaves — retry the item, or abandon it — because a reason alone is not something a person can
  answer (issues #225 and #960; cases `run#aBlockedItemCarriesTheWorkersDecision`,
  `run#aReviewersDecisionOutranksTheWorkers` and `run#blockedItemAsksItsOwnQuestion`).
- **Rule: a stale skip asks its own question, and is never parked on a bare hold.** The verdict says the item's
  claim no longer holds in the tree, which the run cannot close on: the falsification closure owes a measurement
  and a review that a stale skip does not carry. The run writes the decision label, the hold and the one comment
  naming the reason and the choice — retire the item as stale, or re-diagnose it — because a bare hold is reported
  by the pre-screen as held, which is neither work nor a decision, and leaves the item open for good (spec
  `agent-issue-loop`).
- **Rule: a reviewed falsification closes the item as mis-diagnosed, and only on an unchanged tree.** A run that
  measured that the item's premise does not hold holds the evidence that settles it, so it closes the item in the
  settled state a decision not to act records, with the measurement as the comment — under the same `--may-close`
  permission a fix closure rides, and only after the review read the claim. A falsification whose tree moved
  during the review is a change, so it is escalated instead (openspec change `falsified-items-close-in-the-loop`).
- **Rule: the queue reads the whole labelled set, and refuses one it could not cover.** The queue is a query over a
  label, so the set it must read is the items carrying that label — not a fixed number of the tracker's newest
  items, which is a window that the tracker outgrows: the 400 `decisions.sh` asked for left the 53 oldest items of a
  453-item tracker unread, three of them awaiting a decision, while the count printed said how many it had seen
  (#805). `tools/issues/decisions.sh` counts the labelled population first (`gh api graphql` `totalCount`), asks the
  list for a window one item larger than the count, and refuses with exit 3 when the read comes back full — a read
  the tracker overran — printing the set its count was taken over instead of a count over a set it could not cover.

## 5c. The queue's reader and the answer's shape

**The queue's reader is a skill, and it answers the owner's questions rather than the item's.** An item carrying the
decision label is read by `.pi/skills/answer-decision`, which takes its URL, its number or a pre-migration `§N` — or,
with nothing named, prints `tools/issues/decisions.sh` (that listing *is* the answer to "which decisions are waiting",
and ends the turn) and offers the items as one choice when one is wanted — and then lays the fork out **once**, in the
order a decider asks for it: what the item states, every option with at least one worked example, a criteria table, the
risk of each option beside the risk of deciding nothing, and a pro/contra in two views kept apart, the short-term one
priced in this tree's own numbers (files touched, gate minutes, the loop's rounds, decisions still parked) and the
strategic one in what recurs (the cause removed or re-counted, and what the next items hitting the same mechanism would
do to it). The recommendation then states which view decided, because an average of the two is exactly the judgement
this split exists to prevent. It writes nothing before the owner chooses, and the answer leaves through `answer.sh` —
the same writer every other answer leaves through, so a skill that wrote its own comment would be a second writer.

**The answer's shape is the owner's, and it is one message.** Four consequences are part of the shape rather than of a
reviewer's memory. **Two lanes:** the owner's lane carries outcomes in product language and admits no path, identifier
or tool name — a code token there is a defect of the sheet, not a detail of the mechanism, and a name that cannot be
avoided is glossed where it first appears — while the mechanism lives under the one heading that names it
(`.pi/skills/answer-decision/references/answer-shape.md` is the skeleton). **Each
option says what the owner gets, whether it closes the stated problem and at what residue, how it would be known to
have worked, and its risk as a level with the clause that sets it plus the four fields** (if it is wrong and unnoticed,
who it hits, whether it can be undone, what would catch it) — the two no-code contents lines, what the user sees (today
→ after, and who is affected) and what is already settled and not to be reopened, sit beside them, because a decider
signs the outcome, not the mechanism. **The risk is compared, not listed:** a table of the options beside a row for
deciding nothing, since a candidate — the decision label with the loop's own opt-in — spends a slot and the symptom
continues while it waits, and the recommended option states its own risk as plainly as the rejected ones'. **One pass:** the reads of one turn are batched and the
first thing the owner sees after them is the sheet — a turn that narrates progress costs a roundtrip and buys nothing
— and the owner is asked once — one call, a clarifier riding inside it rather than a second turn — in a question whose
choices carry what each option gets and whose context repeats the recommendation. The escalation's option list is a **starting** list, re-priced and completed by whoever reads the tree,
since a run may pre-reject an option on a checkable ground or miss one the tree offers (#725); each figure is marked
measured or claimed, because a number the run wrote is not a number the tree produced; and the cheap calls are named —
`tools/issues/decisions.sh --count` for a number rather than the 13 kB listing, and the item's own reviewer report's
findings block rather than the whole report. `tools/issues/tests/issue-tooling-cases.sh` holds a case for each: the
shape (`decisions#theAnswerShapeIsPinnedInTheReader`), the count (`decisions#theCountIsReportedWithoutReadingTheSet`),
the option's three questions and its risk (`decisions#everyOptionSaysWhatTheOwnerGetsAndWhatItRisks`), the verdict
first (`decisions#theSheetLeadsWithTheVerdict`), the one pass (`decisions#theSheetIsTheFirstThingAfterTheReads`) and
the listing as an answer (`decisions#theListingIsTheAnswerToWhichAreWaiting`), the marked score block and the bracket
it refuses (`decisions#theScoreBlockIsParsed`, `decisions#aNumberOutsideItsBracketEscalates`), and the sheet carrying
no block (`decisions#aSheetWithoutTheBlockStillAnswers`). A shape stated in prose only drifts
silently — that is why the two no-code lines arrived late and why a case now reads them.

**The score is mechanical where the sheet can be read, and a number outside its own bracket escalates rather than
answers.** Each option states which of the four outcomes it implies — `full`, `recounts`, `partial` or `no` — and the
sheet ends in one marked block, the line `<!-- decision-scores -->` above a table of option, points, outcome and
anchor, so a caller reads the numbers instead of guessing at the last table. The four outcomes are the rubric's own
brackets (*full* 8–10, *recounts* 6–7, *partial* 4–5, *no* 0–3), and `tools/issues/decision-sheet-check.sh` compares
each row's number with the bracket its outcome names: a row outside it is a sheet contradicting itself, so the item is
escalated rather than answered, and the number changes or the columns do. A sheet carrying no block answers as it
stands — the block is how a sheet becomes parseable, never a condition on answering an item.

## 5d. The shaping inbox

**The shaping inbox is a third state, and it is neither a hold nor a decision.** Three of the run's verdicts say
that the item's *shape* is wrong rather than that a question is open — `unspecifiable`, `too-wide` and
`not-spec-shaped`, which `roles.shapingVerdicts` names so a project declares its own list. For those
the run writes `agent/needs-shaping` in the same call as the hold and its one comment, whose first line is the
verdict and whose `**The shaping:**` line is the clause behind it; `tools/issues/shaping.sh` lists every open item
carrying the label with exactly that record, and an item carrying it with no statement is named as carrying none. It
counts the items the label selects before it reads them, and asks the list for a window one item larger than that
count, so the window is the inbox's own size rather than a constant of the tool; a read that comes back as full as
that window is refused as `shaping-set-uncovered`, and every listing states the set it was taken over — because an
empty inbox nobody can check is the answer that hides the item (#1094).
A `needs-diagnosis` skip is not one of them: it states a question, so the run escalates it with
`agent/needs-decision` and writes no shaping label (#738).
Its reader is the `.pi/skills/reshape-issue` skill, which reads that listing and proposes a **set**: at least two
distinct mechanisms the item could be reshaped into, or where only one mechanism explains the symptom, that one
mechanism, plus a row that leaves it as it stands, each with a
`file:line` and the cost of taking it, every row scored 0–10 against one rubric — the proven cause removed, the
cost, the residue, and whether the tracker already holds it — with the duplicate column read from
`duplicates.sh`'s fingerprint report and the `nvid` markers rather than from memory, and the set's numbers
carried in the block the decision queue's own sheets are checked by. It writes nothing until the owner chooses,
and then
files children with `create.sh` and records the item's shape with `update.sh`, whose write takes the label off.
It is not a hold, because it says a person owes a reshaping; it is not a decision, because no question is stated —
so it is never escalated and never counted against `LOOP_MAX_DECISIONS`. Its writers are the run's skip path, which
adds it, and the writes that record an outcome — `update.sh`'s state write, `close.sh`'s closure and `answer.sh`'s
transition — which take it off in the same call, so no queue keeps an item somebody already reshaped or closed.
The capability is `shaping-inbox`; the queue is a listing, not a ranking.

## 6. How an item becomes work

```
intake        a person, a check or the one-time import           -> an item, classified by what filed it
grouping      an item with no kind is classified by a pass       -> kind + area, written by the tooling
priority      the band is computed once, with its basis          -> reused while the basis holds
selection     open + a band + the gates, read from labels        -> a ranked working set, no bodies read
eligibility   author allowlisted AND authorisation label present -> authorised for unattended work
discovery     the loop's own cheap checks before spending        -> pre-filtered queue, unjudged
shaping       a verdict that says a person must reshape this    -> agent/needs-shaping, listed by tools/issues/shaping.sh
```

The split matters: **a script decides what can be decided cheaply** (kind, state, author, whether the code
an item cites still exists, whether a device is needed) and **interpretation is spent only where it is
unavoidable** — grouping an item, scoring it, judging whether one cause explains a symptom. The prose
backlog had no such split: every reading interpreted everything.

The intake step is a write, so it is the filing path's job to make an item exist in a selector's queue: a finding
states its `class` and its `category`, and `tools/issues/create.sh` files both as labels of their namespaces — the
fields are required, a value outside the closed vocabulary is refused rather than dropped, and a field that
contradicts the labels the same finding carries is the one-value-per-namespace refusal.


The last of those cheap decisions has a home of its own: **what counts as a citation** is defined once, in
`tools/issues/lib.sh` (`stale-citation-resolution`), and asked by the loop's pre-screen and by
`tools/issues/resolve-stale.sh` — so detection and repair cannot disagree about a body. A citation that
resolves by a suffix of a tracked path, inside a submodule, or as an artefact the project generates is not
staleness; only a name nothing accounts for is, and that one is now **reported**, not refused or parked — a
path the tree does not hold may be one the change itself creates (#281). Measured 2026-10-18: the extraction
before that shared rule was wrong about 48 of 49 verdicts, and two thirds of an authorised set was excluded
over prose.

The same split now reaches a **change**, not only an item: what a change leaves open is *declared*, never inferred
from prose — `design.md` carries `## Open decisions` whose first non-empty line is either the first decision it
leaves to a person or `none`, every `#### Scenario:` in its spec delta carries a `**Case**:` line, and `proposal.md`
records a `surface:` count beside the command that took it. `tools/check-change-readiness.sh` reads those three
artifacts and nothing else and prints one `LOOP-CHANGE-READY:` verdict, refusing by name (`declaration-missing`,
`open-decision`, `scenario-without-case`, `surface-missing`, `surface-command-missing`, `change-unreadable`); the
vocabulary, the cases and the mutation list are the capability `change-readiness`. It judges a declaration and never
the meaning of a section, so a `## Open Questions` entry that defers is not a refusal.

The **unclaimed case count** is the number read beside that verdict: `tools/check-case-names.sh` resolves every
`**Case**:` line in a shipped spec to the one declared harness that runs it (`tools/case-harnesses.json`), refuses a
name no row lists and a full name two rows share, and prints the cases no scenario names as `unclaimed=` — a count,
never a refusal, because a case may prove its harness rather than a requirement. Both numbers come from the same
kind of declaration, so a filing path quotes neither from memory.

The same writer asks the item the question the shapes answer, and it is a refusal rather than a warning, because a
warning is a thing a session learns to ignore. A finding carries **one** shape: a `cause` — the `file:line` of the
mechanism, the case that exercises it and the tallies that case reported — makes it tier A, and a `change` — the
OpenSpec change it will be worked as, which the readiness checker above must report `ok`, with the forks that
change left open already answered — makes it tier B. Neither is refused; both is refused, because which shape the
work takes is not the writer's decision. The shape lands in the item's body record as `tier`, with `change` for
tier B, and a tier-B item's answers are commented on it, in the form `tools/issues/answer.sh` records, before any
state label moves. Two callers are exempt and say so on the item (`exempt`): the check registry, whose failing case
is its cause, and the reconciler, whose findings are historical records. The requirements are the capability
`backlog-source-of-truth`; the writer is `tools/issues/create.sh` and the session's verb is the `file-finding` skill.

Three facts about a tier-B change, because the run has to carry it: the change is **committed with the item's first
work**, on the item's branch, so the forge carries it to `main` and an item that never lands keeps its plan on a branch
a person can fetch (`.gitignore` no longer ignores `openspec/changes/*/`, issue #1455); the run **copies** it into the
item's worktree before the worker starts and records the copy (`worktree.sh start-item --change`), writing
`x-issue: <N>` into the copy's `.openspec.yaml` from the number the item already has; and the run **removes the
source copy** in the project tree after that first commit carries it, naming the deletion in the run's record
(`change-source-removed`). The item's closure, not the leftover's absence, is what stops a second consume. The clean
command still reports and removes a source an older run consumed (`tools/loop/loop-clean.sh`): what names that source
once the run is over is the item's own `items/<issue>/change-copy.json` and its `item-result` line in the run's event
record, not the state's `changeCopies` — the next run's `init` replaces it, so a source a past run consumed was named
by nothing while eight of them stood in `openspec/changes/` as in-progress (issue #1114) — and a source whose own
`tasks.md` carries a checked task is kept rather than removed, because the archived twin of a change worked in slices
is the earlier slice's, not this one's. Two consequences: the copy is the authority, so an edit to the source while
the item runs is recorded and not merged, and a change the tree does not hold, or one the readiness check no longer
passes, refuses the item before any child starts. A change declaring `x-issue: none` owes no item and is refused the
same way as `change-unreadable`, and a change the base already carries is never overwritten from the working tree —
the copy-in refuses and names both paths, as does a restore over a live copy, naming the live copy and the archived
one it would move back. The requirements are `agent-issue-loop`'s — "A change the item names
is handed to its worktree" and its three neighbours; the pre-screen's refusal is `change-not-ready`.

Three consequences the design takes as decisions, not accidents:

- the pass is **bounded per run**, so a project-wide vocabulary change becomes a sequence of bounded runs
  rather than one sweep of the whole backlog;
- **selection never samples**: it examines every item and skips by an unchanged basis, because skipping an
  item that had changed would leave a wrong priority in place indefinitely; and the set it examines is the
  tracker's own **counted** set — counted before the read, and a read that comes back as full as the window it
  was asked for is refused rather than reported as coverage;
- the conditions that **gate** an item are derived from labels at reading time and never stored with the
  priority, because they move far more often than a score does.

## 7. The loop
`Backlog.md` §7 is an index. The loop's procedure — its phases, the bounds on a child, the gate and its suite,
the refusals it records and the leftovers it reports — is `guidelines/Backlog.recipes.md`, one sub-section per
anchor below. Each anchor names a section number this document carries, so a citation of `§7` still resolves and a
reader lands on the phase they need. A tier-B item's prepared change reaches the child as its `ITEM_CHANGE` block (§7a).

Two files describe the engine before a person edits it, and both are declarations the loop's suite reads:
`tools/loop/layout.tsv` carries one row per script under `tools/loop/` — its line bound, the order the entry sources
it at, the functions it owns and the event kinds it prints — and `tools/loop/shared.tsv` carries one row per name one
engine file assigns and another reads. The layout row is also where a person fixing the engine looks first: the
behaviour a report line or a refusal comes from lives in the file whose `owns` cell names its function, so the edit
and the case declarations that follow it name the same file. A change that lengthens an engine script past its row's
bound, defines a function in a file that does not own it, prints a kind its row does not carry, shares a name across
two files, or alters the source order reddens `tools/loop/tests/loop-selftest.sh` and needs the row corrected in the
same change, with a reason beside the number it moves.

**The protocol's one owner is the core.** `tools/loop/core/` is the loop's typed half: a verb answers one JSON
document, a field it does not declare is refused, and the fields a state may carry are named in one place rather than
spelled in a `jq` expression at each of the scripts' call sites. `lib.sh`'s `loop_core` compiles it once per digest of
its own sources (`javac --release 17`, into a cache keyed by that digest) and hands a verb one call, so the boundary
still costs a process and nothing else: the supervision, the gate, the git work and the prompts stay shell, because a
JVM supervises badly and dies badly inside the group the run kills. The core's cases are `core#…` cases in
`tools/loop/tests/loop-cases.sh`, listed by the core itself (`loop_core --cases`) and pooled with the shell's, so a
core case is never one that exists and does not run. Where a value crosses between two halves of the engine, it
crosses as a typed value here; a rename then costs a compile instead of a full suite.

The run's own record stands beside the state file: `loop_emit`, in `tools/loop/lib.sh`, appends one JSON object per
fact to `$LOOP_RUN_EVENTS` (`run-events.jsonl`, in the state directory) and renders the human line from the same row
of `tools/loop/events.tsv`. One file holds every run of this project: a run's facts are the rows after its
`run-start`, and a rotation can split a run across two files, so a rotated record is a lower bound — so a past run
is counted from its record instead of a transcript. The state file stays the authority; the record is what the run did.

A guard's comment cites the issue that put it there. `tools/loop/census.sh` counts the guards whose cited item is
closed, whose refusal no case carries, and whose comment cites no issue — the number a person reads before retiring
one (`guidelines/Backlog.recipes.md` section 7d). No run consults it.

## 7a. Running one item: the script, the child and the package

The run's script, the child's prompt and the result bound are `guidelines/Backlog.recipes.md` §7a.

## 7b. What an item costs, and the bounds on it

The item's cost, the clock, the memory floor, the provider's quota wait, the turn bound, the context bound and the
gate-step bound are `guidelines/Backlog.recipes.md` §7b.

## 7c. The gate and its suite

The gate's configuration, `{base}` narrowing, the case pool and the suite lease are
`guidelines/Backlog.recipes.md` §7c.

## 7d. Refusals, records and the landing

A child that never started, a phase that answered nothing, a dirty tree, commit identity, the branch and the merge,
adoption and the numbers are `guidelines/Backlog.recipes.md` §7d.

## 7e. Leftovers, the report and the queue

The scratch root, the leftovers sweep and the report are `guidelines/Backlog.recipes.md` §7e.

## 8. The human lane
The human lane is the sibling workflow that answers what the loop may not decide. Its protocol and the escalation
it carries are `guidelines/Backlog.recipes.md` §8.

## 12. The decisions, and why
The decisions and the alternatives each eliminated are `guidelines/Backlog.why.md` §12.

## 13. Deferred, and why
What is deferred, and why it is deferred is `guidelines/Backlog.why.md` §13.

## 14. Keeping this document honest

- **Status is a section, not a footnote** (§1). When a change lands, its row moves and its sections are
  corrected in the same change — each of the seven carries that task.
- **Every claim here has a home elsewhere** for its detail: a spec for behaviour, a `design.md` for
  reasoning, a skill for the recipe. If a claim has no such home, it is a concept this document owns and it
  belongs in §4 as an invariant with a falsifying observation.
- **Rule: a reversal is recorded, not deleted.** A decision that is later reversed moves to §13 or is annotated
  in §12 with what replaced it and why; `Design.md` §13 does the same for the app's superseded decisions.
- **The routing table must name this document.** `tools/check-doc-routes.sh` fails when a guideline is
  unrouted, so AGENTS.md's Documentation Map carries a row for it and CI proves the row resolves.
- **A section reference a body writes resolves too.** The same check resolves the references a guideline
  *body* makes to another guideline document, and refuses a bare number that document uses twice — the
  reason a `§14` of `MapFrames.md` is written with its heading text.
- **The concept is not the implementation.** If an invariant here and a spec disagree, the spec decides
  behaviour and this document is wrong: fix it here, in the same change.
