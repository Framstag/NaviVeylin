# Backlog workflow — writers, the decision queue, and how an item becomes work

The backlog's writing rules and its item flow: who may write what, the decision queue and its reader, the
shaping inbox, and how an item becomes work. The concept — what an item is, what the tracker holds and the
invariants — is `guidelines/Backlog.md`; the tooling over it is `guidelines/BacklogTooling.md`.

**Read the section that owns your topic, not this whole document.** The section list is
`tools/look.sh '^## ' --path guidelines/BacklogWorkflow.md`; AGENTS.md's Documentation Map routes a kind of
change here.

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
is its cause, and the reconciler, whose findings are historical records. A third exemption is the profile's own: a
shape-less finding whose class is `roles.unshapedClass` — an idea, a thing worth doing that nobody has yet decided
*how* to do — is filed with its exemption recorded on the item, is never proposed by the classify pass whose
`roles.classifyClasses` leaves it out, and is left out of the pre-screen with the verdict `unshaped` (neither
refused nor settled, and no refusal label written). A project that declares no unshaped class keeps the two-shape
rule unchanged. The requirements are the capability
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

