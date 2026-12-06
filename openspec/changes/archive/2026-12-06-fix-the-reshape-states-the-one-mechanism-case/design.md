# Design — the requirement carries the case the reader already states

## The root cause

The shipped requirement's enumeration sentence (`openspec/specs/shaping-inbox/spec.md:143`) states an unconditional
count of two mechanisms, and the guideline paragraph that summarises it (`guidelines/Backlog.md:328`) repeats it. The
reader refuses to pad a set (`.pi/skills/reshape-issue/SKILL.md:62`) and the requirement's own scenarios allow one
mechanism beside the leave-it row (`openspec/specs/shaping-inbox/spec.md:157` and `:165`), so the requirement denies
a case its own reader and its own scenarios allow.

## The single fix

The requirement's enumeration sentence carries the case, in the reader's words:

> at least two distinct mechanisms the item could be answered by, or where only one mechanism explains the symptom,
> that one mechanism, plus the row that leaves the item as it stands

The guideline paragraph carries the same clause, and the reader's three summary sentences — the front-matter
description (`:3`), section 2's opening (`:51`) and the sentence that refuses a padded set (`:63`) — say it in the
same words. Nothing else changes: the rubric, the score block, the duplicate column, the reader's row forms and the
seven scenarios the requirement already holds are untouched.

## The choice, and why this design records it

The review that refused the previous change left the direction open: "Either the requirement and the guideline
paragraph must carry the exception the skill and the scenarios already state, or the exception must be removed from
the skill and from the two scenarios and ≥2 mechanisms must be mandatory as the requirement says; the choice must be
recorded in design.md (and in the change's `## Open decisions`, which currently says `none`)."

This change takes the first branch, for three reasons the tree itself supplies:

1. The reader refuses to pad a set (`.pi/skills/reshape-issue/SKILL.md:62`), and the two scenarios of the shipped
   requirement allow the one-mechanism case in the same words. Removing the exception from the reader and the
   scenarios would leave the reader with no answer for the item whose symptom one mechanism explains: it would have
   to invent a second mechanism — the padding the reader refuses — or refuse to propose at all, and neither is a rule
   the tree states. That is a new behaviour, not a correction.
2. The alternative is a rule change; this is a correction. The reader's behaviour, the rubric, the block and the
   scenarios stay as they are, and only the two sentences that disagree with them change, into the words the reader
   already uses.
3. The question the reader answers is the owner's choice between a shape and leaving the item as it stands, and that
   choice is the two rows the reader already offers; the count of mechanisms is a means to it, not the obligation
   itself.

## Blast radius

- `openspec/specs/shaping-inbox/spec.md` — the requirement "The inbox is read by a consumer that proposes and never
  decides" carries the one-mechanism case, and one scenario names it. Its other seven scenarios are unchanged.
- `guidelines/Backlog.md` §5 — the paragraph that names the reader's act (`:328`) carries the same clause.
- `.pi/skills/reshape-issue/SKILL.md` — the front-matter description, section 2's opening sentence and the sentence
  that refuses a padded set say the case in the same words; the row forms, the rubric, the block and every other
  sentence are unchanged.
- `tools/issues/tests/issue-tooling-cases.sh` — one case added (`shaping#theOneMechanismCaseIsStated`) over the three
  documents, plus its registration in `ISSUES_SHELL_CASES` and in the dispatcher.
- `openspec/changes/archive/2026-12-06-fix-the-reshape-reader-prices-a-set/design.md` — the refused change's plan is
  annotated with the case and the change that records it, so the record shows the correction rather than a silent
  rewrite.
- No compiled file, no Gradle source, no fixture: the delta is prose four files share and the case that holds it.

## Rollback

Revert the four live files — the requirement's sentence, the guideline's clause, the reader's three sentences and the
case — and the annotation in the refused change's design goes with them.

## The alternatives the evidence eliminated

- *Make two mechanisms mandatory in the reader and in the scenarios.* It contradicts the reader's own refusal to pad a
  set, and it needs a rule for the item whose symptom one mechanism explains: a new behaviour, not a correction.
- *Leave the requirement and change the reader's row forms.* The row forms are not what the review found in conflict;
  the reader's rule and the two scenarios are, and they agree with each other.
- *Delete the exception from the shipped requirement without recording it.* The contract would then demand a set the
  reader refuses to produce, and the next reader of the requirement would find the contradiction again.

## Open decisions

none
