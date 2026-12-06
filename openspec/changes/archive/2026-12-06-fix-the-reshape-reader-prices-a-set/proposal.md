# Fix: the reshape reader proposes a ranked, priced set of shapes

- LOOP-ROUTE: guidelines/Backlog.md §5

## Why

**Observed.** `.pi/skills/reshape-issue/SKILL.md` section 2 states the reader's whole proposal in one sentence —
"Two proposal forms, and every item takes exactly one" — and offers the owner a shape with no price beside it and no
second shape to compare it against. `guidelines/Backlog.md:328` and
`openspec/specs/shaping-inbox/spec.md` ("The inbox is read by a consumer that proposes and never decides") repeat the
same obligation, so all three name the same act: propose *one* shape or *one* set of children, stop.

**The mechanism, in one sentence.** The reader's output is a single shape, so there is nothing to rank: no option set
exists, no score can be given, and no rule can choose — the owner is handed one proposal and can only accept it,
amend it blind, or reject it, while the tracker already holds the tooling that could have priced the alternatives
(`tools/issues/duplicates.sh`'s fingerprint groups, the `nvid` markers, and the decision queue's own score block).

**What the item delivers.** Section 2 of the reader becomes an enumeration obligation: at least two distinct
mechanisms, plus the row that leaves the item as it stands. A section 3 prices every row by a rubric of its own — the
proven cause it removes, its cost, its residue, and whether the child already exists, that last one decided
mechanically by `tools/issues/duplicates.sh`, `issues_core Fingerprint` over the four fields `create.sh` hashes, and
`tools/issues/list.sh --id N`. A section 4 scores the set in the block the decision queue already parses
(`<!-- decision-scores -->`, one row per shape, the four outcomes and their brackets), checked by
`tools/issues/decision-sheet-check.sh` before the set is presented. Nothing is written before the owner chooses and
nothing leaves except through `tools/issues/create.sh` and `tools/issues/update.sh` — both unchanged.

**The red test.** `shaping#theSetCarriesTwoDistinctMechanisms`,
`shaping#everyRowIsPricedByTheRubric`, `shaping#theDuplicateRowIsDecidedMechanically` and
`shaping#theSetIsScoredInTheQueuesBlock` are four cases over the reader's own text, in the shape
`case_shaping_theConsumerProposesFromTheItemsOwnStatement` already has. On HEAD the first of them fails with the
sentence the defect is:

```
FAIL shaping#theSetCarriesTwoDistinctMechanisms
  the reader must offer at least two distinct mechanisms, and it says "Two proposal forms, and every item takes exactly one"
```

Recorded in `evidence/red-on-head.log` (and `.pi/issue-loop/items/1171/red-on-head.log`), taken
2026-12-06T01:40:00+01:00 with `bash tools/issues/tests/issue-tooling-selftest.sh --case 'shaping#theSetCarriesTwoDistinctMechanisms'`.
The suite prints a per-case PASS/FAIL tally rather than JUnit XML, so the log is the whole of what the case printed.

**Surface.** `./tools/look.sh 'one mechanism'` — 107 matches in 95 files; the live ones are
`.pi/skills/reshape-issue/SKILL.md` (the row forms this change keeps), `openspec/specs/shaping-inbox/spec.md` (2,
the requirement and scenario this change replaces), `guidelines/Backlog.md` (1) and
`tools/issues/tests/issue-tooling-cases.sh` (1, the case that asserts the row form), and the rest is archived
evidence logs, which are a record and are not edited. `./tools/look.sh 'reshape-issue'` — 52 matches in 22 files;
live ones are the case file (3), `guidelines/Backlog.md` (1) and `openspec/specs/issue-backlog/spec.md` (2, the
requirement that a filing skill names `--type` and `--parent`, which this change keeps).

surface: 4 cases added, 0 rewritten, 0 fixtures realigned — `./tools/look.sh 'reshape-issue'` (52 matches in 22
files), with the four names read back out of `tools/issues/tests/issue-tooling-cases.sh`.

**Eligibility.** One root cause (the reader proposes one shape, so no set exists to price or rank); one change
follows, because the score block, its four outcomes and the fingerprint tooling already exist and are quoted rather
than invented, so no design fork is opened and no recorded decision is reversed; the red cases assert the presence of
named clauses rather than "better"; correctness is decidable by the issue tooling's own host suite, with no build and
no device; and the delta fits one capability (`shaping-inbox`) and four live files.
