# Backlog — the concept

The project's backlog: where an item comes from, what the tracker holds about it, the invariants, and the
decisions behind each of those with the alternatives they eliminated. Who may write what, the decision queue,
the shaping inbox and how an item becomes work are `guidelines/BacklogWorkflow.md`. The tooling that keeps it
honest — the declared checks, its portability, and where an agent runs — is `guidelines/BacklogTooling.md`,
which carries those sections under their own numbers.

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

Moved to `BacklogWorkflow.md` §5.

## 5a. The decision queue's rules

Moved to `BacklogWorkflow.md` §5a.

## 5b. The questions a block and a skip ask

Moved to `BacklogWorkflow.md` §5b.

## 5c. The queue's reader and the answer's shape

Moved to `BacklogWorkflow.md` §5c.

## 5d. The shaping inbox

Moved to `BacklogWorkflow.md` §5d.

## 6. How an item becomes work

Moved to `BacklogWorkflow.md` §6.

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
