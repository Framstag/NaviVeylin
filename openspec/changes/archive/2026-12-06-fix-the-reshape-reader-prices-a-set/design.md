# Design — the reader's set, its rubric and its block

## The root cause

At the base commit `6977e368`, `reshape-issue` proposes one shape per item, and four places said so:
`.pi/skills/reshape-issue/SKILL.md:50` ("Two proposal forms, and every item takes exactly one"), the skill's own
front-matter description ("either the single mechanism the item lacks or the children it splits into"), the step
that presented the proposal ("the one mechanism or the children"), and `guidelines/Backlog.md:328` beside
`shaping-inbox`'s requirement. One shape is not a choice — there
is no second row to compare it against, no number that could say how much of the symptom it removes, and no rule that
could pick between two mechanisms when both are plausible. The reader's judgement therefore stays where the item found
it: unstated, unpriced, and unanswerable by the owner who has to take it.

## The single fix

The reader's output becomes a **set**, priced by a rubric, scored in a block that already exists.

1. **Enumerate.** At least two distinct mechanisms, plus the row that leaves the item as it stands. Two shapes that
   differ only in wording are one shape: the second must explain the same symptom by a different mechanism or answer a
   different clause. The two forms the reader already documents (one mechanism / a set of children) become the two
   *row* forms, so the existing contract is widened rather than replaced.
2. **Price.** One table, one row per shape, four columns: the **proven cause** it removes (*yes* / *partly* / *no*,
   read off whether its child carries a `file:line` whose defect explains the symptom), its **cost** (files, gate
   minutes, `rounds to land`), its **residue** (what the item still owes afterwards), and whether the child is a
   **duplicate** — the one column a machine answers.
3. **Score.** The set ends in the block the decision queue's sheets already carry: `<!-- decision-scores -->` and one
   row of `option | points | outcome | anchor`, the four outcomes being the block's own brackets (`full` 8–10,
   `recounts` 6–7, `partial` 4–5, `no` 0–3). `tools/issues/decision-sheet-check.sh` reads it, unchanged, so the two
   skills are compared by the same reader and no second vocabulary of scores is created.
4. **Decide the duplicate column mechanically.** `tools/issues/duplicates.sh --dry-run --json` prints the tracker's
   own fingerprint groups and `nvid` collisions; the candidate child's digest is the engine's own
   (`issues_core Fingerprint` over `class`, `category`, `claim`, `anchor` — the four fields `create.sh:379` hashes);
   and a `§N` citation is resolved by `tools/issues/list.sh --id N`, whose exit `4` means nothing carries it. A row
   whose child already exists is a pointer (`#N`), scored as one.

**The one-mechanism case, recorded later.** Step 1 above reads as unconditional, and the requirement and the
guideline paragraph it fed repeated it that way. The reader's own rule
(`.pi/skills/reshape-issue/SKILL.md:63`) and this change's own scenarios already allowed the case where only one
mechanism explains the symptom — the set is that row and the row that leaves the item as it stands. The change
`fix-the-reshape-states-the-one-mechanism-case` (2026-12-06) records that case in the requirement, the guideline
paragraph and the reader's summary sentences; step 1 above is left as the plan stood, because a reversal is recorded
and not deleted (`guidelines/Backlog.md` §14).

## Why reshape may be looser than the decision queue

`answer-decision` cannot afford a wrong answer: a wrong answer authorises a night of unattended work, so its sheet
carries six lines per option, two views and a risk table. A wrong reshape leaves a duplicate or a bad mechanism in the
tracker, and `tools/issues/duplicates.sh`, `cleanup-todo` and `close-issue` already recover those. So the reshape
rubric is four columns and no risk table: the cost of being wrong is a closed duplicate, not a night of work.

## Blast radius

- `.pi/skills/reshape-issue/SKILL.md` — the front-matter description states the set, section 2 becomes the
  enumeration obligation, section 3 the rubric and the mechanical duplicate column, section 4 the score block, and
  the presenter in section 6 names the set and its block; the filing-shape and approval sections are unchanged apart
  from their numbers.
- `guidelines/Backlog.md` §5 — the sentence that names the reader's act (`:328`) states the set, the rubric and the
  block beside the capability it owns.
- `openspec/specs/shaping-inbox/spec.md` — the requirement "The inbox is read by a consumer that proposes and never
  decides" gains the enumeration, the rubric, the duplicate column and the block, one scenario each, and its first
  scenario's outcome clause stops offering "one mechanism or a set of children".
- `tools/issues/tests/issue-tooling-cases.sh` — 4 cases added beside the three `case_shaping_*` cases that hold this
  reader today, plus their registration in `ISSUES_SHELL_CASES` and the dispatcher.
- No compiled file, no Gradle source, no fixture: the delta is prose three files share and the cases that hold it.

## Nothing is refused by accident

- The reader's existing cases keep passing: "one mechanism", "children", `file:line`, the exact sentence "It writes
  nothing before the owner chooses: no label, no comment, no body edit and no child item", `agent/needs-shaping`,
  `tools/issues/create.sh`, `tools/issues/update.sh` and "takes the shaping label off" are all still in the text, and
  `--type` / `--parent` are untouched (`openspec/specs/issue-backlog/spec.md`).
- The score block stays **optional** in the reader's own terms: a set whose numbers contradict its rubric is the
  reader's own defect, but nothing in `decision-sheet-check.sh` gates the owner, and no tracker write depends on it.
- The scratch sheet (a file in the session's scratch directory) is not a tracker write, so the "writes nothing
  before the owner chooses" clause keeps its meaning: no label, no comment, no body edit, no child item.

## Rollback

`git revert` of one commit plus the archive move. No verb, no case harness and no profile key is added, so the revert
restores the reader's single-shape contract exactly as it stands on the base.

## Alternatives the evidence eliminated

- **Reuse `answer-decision`'s six-line option block** — rejected: that shape exists because a wrong *answer* authorises
  a night of work; a reshape's worst case is a duplicate the tooling already closes. Copying it would price a shape at
  four times its cost and make the two skills disagree about what a row means.
- **Compute the number from the rubric instead of stating it** — rejected: "proven cause" and "residue" are clauses of
  prose, not machine-readable fields, so a derivation would need a second reader with its own cases. The score block
  already exists and already refuses a row outside its bracket; that is the half a machine can decide.
- **Let `duplicates.sh` answer the duplicate column for a candidate** — rejected: it reports groups the tracker already
  holds (two or more items), and the case that matters here is a candidate matching exactly *one* existing item. The
  engine's own fingerprint plus `list.sh --id` covers both, and `create.sh` refuses the same digest at filing time.
- **Refuse a reshape whose set carries one row** — rejected: a refusal gate is a new verb and a new vocabulary of
  transitions, and the item asks the reader to offer more, not the writer to reject less.

## Open decisions

none
