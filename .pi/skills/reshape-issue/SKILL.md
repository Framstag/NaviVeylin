---
name: reshape-issue
description: Reads the shaping inbox — the open items carrying `agent/needs-shaping`, whose one comment states the run's verdict and the clause behind it — and proposes a reshape for each — a ranked, priced set of shapes — at least two distinct mechanisms the item could be reshaped into, or, where only one mechanism explains the symptom, that one mechanism, plus the row that leaves it as it stands, each naming a `file:line` read in the tree and priced by the reader's own rubric, with the set scored in the block the decision queue already parses. Stops for the owner, writes nothing before the owner chooses, and leaves through `tools/issues/create.sh` and `tools/issues/update.sh`. Use when asked "what is waiting to be shaped", "work the shaping inbox", or when a run has handed an item back with `agent/needs-shaping` and nobody has touched it since.
---

# Reshape an item the inbox holds

The inbox is a **third state**: not a hold (a person owes a reshaping, not a wait) and not a decision (no
question was stated). `tools/issues/shaping.sh` lists it. This skill is its reader — the only path from the
label to work, because the run that wrote the label refuses to guess what the shape should be.

The act is one: **read the item, read the tree, propose a priced set of shapes, stop.** The owner is the one who decides a
design question (`guidelines/Backlog.md` §5, "Who may write what"), and which mechanism is the defect is that
question. So this skill proposes and never decides.

## When to use it, and when not to

Use it when:

- the inbox is non-empty and a person asks what is in it, or to work it
- a run handed an item back and the label has sat since — the state's own author is the first reader who needs
  this path
- an epic in the inbox needs splitting and the children's causes have to be found before anything is filed

Do not use it to:

- **answer a decision.** An item carrying `agent/needs-decision` is the decision queue's —
  `tools/issues/decisions.sh` lists it, and `update-issue` records the answer.
- **rank or pick what to work on next.** The shaping inbox is a listing, not a ranking
  (`guidelines/Backlog.md` §5); that is `triage-todo`, and its items are exactly the ones no run may start.
- **write anything on its own judgement.** No label, no comment, no child before the owner chooses.
- **close an item.** A reshape that ends as "not worth doing" is the owner's closure, through `close-issue`.

## 1. Read the queue, in one call

```bash
tools/issues/shaping.sh --json            # every open item carrying the label, with its statement
```

Each entry carries the item's **verdict** and the **clause** behind it, taken from the item's own comment.
Repeat them as the queue printed them — quote the verdict word and the clause verbatim, never as a summary of
your own. An item the queue names as carrying no statement is proposed with that fact first: a reshape of an
item nobody can read is a question to the owner, not a guess.

Read the body of an item only once the queue has named it: the labels and the statement decide *which* item,
the body decides *what*.

## 2. Find the shapes it is missing, in the tree

The act is a **set, priced**: one shape is a guess the owner cannot compare. Every item is proposed as **at least
two distinct mechanisms** it could be reshaped into, or, where only one mechanism explains the symptom, that one
mechanism, plus **the row that leaves it as it stands**. A row is a *mechanism*, not a form — the two forms a
mechanism takes are

- **One mechanism.** The item holds one defect and the verdict was only that nobody stated it — name the mechanism
  that explains the symptom, in one sentence, with the `file:line` you read that shows it. This is one row, never
  the whole proposal.
- **The children it splits into.** The item is wider than one change: name each child as its own item-shaped
  statement, each with the `file:line` it rests on, and each as its own row.
- **leave it.** The item keeps its label and its statement, and nothing is spent. This row is in every set.

Two mechanisms that **differ only in wording are one shape**, so a set padded to reach the count is refused: the
rows have to explain the symptom by different mechanisms, and where only one mechanism explains the symptom, the
set is that row and the row that leaves it.

Every proposal names the pointer it read **in this tree**, at the line it read, and the cost of taking it. A
proposal without a `file:line` is a guess, and the owner cannot price it. Where a proposal rests on a run or a
measurement rather than a pointer, name the command and quote its output instead.

The clause is the requirement the item was measured against: read the guideline section or the capability spec
it names, and propose the shape that makes the item falsifiable — a WHEN/THEN whose case can be run.

## 3. Price every row by the rubric

A row with no price is a shape the owner can only accept or reject blind, so every row carries the same four
columns before it is presented:

| column | what it holds |
|---|---|
| **proven cause** | whether the row takes away the mechanism the item names, or re-counts it behind a smaller symptom |
| **cost** | the files it touches, the change it needs, the check that proves it, and its **rounds to land** — the loop's own unit, never an adjective |
| **residue** | what the row leaves owed, and who owes it |
| **duplicate** | whether the tracker already holds the child the row would file |

**The duplicate column is the tracker's answer, not a memory.** Before the set is presented, run
`tools/issues/duplicates.sh --dry-run --json` and read the groups it prints; a row whose claim one of those groups
already holds carries that item's number. A child claiming a marker an item already claims is the `nvid`
collision, and `tools/issues/list.sh --id N` resolves it. The fingerprint underneath is `issues_core Fingerprint`
over the fields `create.sh` hashes, which `tools/issues/create.sh` re-computes and refuses at filing time with
`exit 4` — that is the backstop, not the check. A reader that re-counts any of the three is the second vocabulary
this rubric refuses.

## 4. Score the set in the block the queue already parses

The set is compared the way the owner already compares options, so it ends in the decision queue's own block: one
integer 0–10 per row, read off the row's own columns and never re-derived, under the four outcomes and the
brackets they imply:

| points | outcome | what the row is, read off its own columns |
|---|---|---|
| 8–10 | `full` | the proven cause removed and the cost priced; 10 leaves nothing owed, 8–9 one of a named residue or a Medium risk |
| 6–7 | `recounts` | the cause is re-counted — the symptom moves rather than ends — or the row buys work that is undone later |
| 4–5 | `partial` | the cause survives behind a smaller symptom |
| 0–3 | `no` | the item stays as it is, the row buys the symptom, or its cost is unowned |

The last thing the proposal carries is the marked block, one row per shape:

```markdown
<!-- decision-scores -->
| option | points | outcome | anchor |
|---|---|---|---|
| 1 | 8 | full | the clause of this proposal the number rests on |
| leave it | 1 | no | the clause that leaves the item as it is |
```

The row that leaves it as it stands is **scored on the same scale** as the rest — a baseline with no number is the
row the owner ends up comparing everything else against by eye. **The row you recommend holds the highest number.**
A rejected row that outscores it means the proposal changed its mind halfway, so say which half changed: a delta of
1 is a tie and names the one clause that broke it, and 4 or more says the row was never a live choice.

`tools/issues/decision-sheet-check.sh <the sheet>` reads the block before the owner sees it, and escalates a row
outside its own bracket: a sheet the checker refuses is not presented. The sheet is a scratch file in the session's
scratch directory — never a tracker write — and the block is the last thing it carries. The check's last line is the rank
rule's verdict (issue #1180), and it belongs to the answer sheet, whose recommendation names a transition; a reshape
sheet ends in a filing, so it earns the bracket check alone. The numbers are not stated here: they live in the project
profile under `decisionScores.autoAnswer` (`tools/tooling.json`), and a threshold written in a second place drifts.

## 5. Say how each child would be filed

`tools/issues/create.sh` refuses a finding that carries no `cause` and no `change` (`shape-missing`): a child is
either a **tier-A finding** — a cause, i.e. a `file:line` whose defect explains it, plus the case that exercises
it — or it needs a change planned first, and the skill files it only once that plan exists.

So state, per child, which of the two it is:

- **filed now**: the child carries a cause, its pointer resolves in this tree, and a case names the behaviour
- **proposed only**: the cause is not yet proven — the child stays a proposal until it is planned

Never file a shape-less child to get it out of the inbox, and never re-shape a refusal into another finding: if
the claim changed, the child is a new item and the old one is closed with its reason.

## 6. Stop — it writes nothing before the owner chooses

Present the proposal: the item, the verdict and clause quoted, then the set — at least two mechanisms, or one
mechanism and the row that leaves it as it stands — every row with its `file:line`, its rubric and its points, the
score block last, and per child which filing shape it has. Then stop.

It writes nothing before the owner chooses: no label, no comment, no body edit and no child item — so the item
keeps `agent/needs-shaping` and its statement, and the queue still lists it. The proposal is the session's output;
the reshape is the owner's.

## 7. On approval, leave through the writers that already exist

The owner picks one proposal, or amends it. Then, and only then:

```bash
tools/issues/create.sh --type Task --parent <the container's number> ...   # once per child, with its cause and its case
tools/issues/update.sh <issue> --body ... --status open   # once for the item's own new shape
```

`create.sh` refuses an untyped child of a container (`child-untyped`) and reads the parent link back, repairing it
once and failing loudly when it still does not land. After the last child is filed, read the container's sub-issues
back (`gh api repos/{owner}/{repo}/issues/<the container's number>/sub_issues --jq 'map(.number)'`) and confirm
every child is listed; a child that is missing is linked with `tools/issues/update.sh <child> --parent <the
container's number> --type Task`. Do not report a reshape as done while the container lists fewer children than
the comment names — an unlinked child leaves the container looking empty and the loop refuses it as work.

Every child's call carries `--type` and `--parent` beside the cause it files: the two are the tracker's own
classification and not labels, the child's type is one of the types the account declares (`Task` under a container)
and the parent is the container's number. `roles.containerType` in `tools/tooling.json` names the type this
repository treats as a container; a child filed without the two flags appears under no container, which is what #911
paid for (`guidelines/Backlog.md` §3).

`update.sh`'s write **takes the shaping label off** in the same call that records the new shape, so the queue
no longer lists the item — this is `shaping-inbox`'s "Leaving the inbox is an existing writer's act". No other
write path: no direct tracker call, no new verb, no second vocabulary of transitions.

If the owner rejects every proposal, say so and stop; the item keeps its label, and whether it is retired is the
owner's closure, not this skill's.

## What this skill never does

- writes a label, a comment or a body without the owner's choice
- files a child that carries neither a cause nor a change
- ranks the inbox, prices a band, or names what to start next
- decides which mechanism is the defect — it proposes, with a pointer, and the owner decides
- touches `tools/issues/shaping.sh`, `decisions.sh` or `answer.sh`: the queue and the decision path are read-only
  to it
