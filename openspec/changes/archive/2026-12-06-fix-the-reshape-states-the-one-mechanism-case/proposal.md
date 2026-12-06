# Fix: the reshape states the one-mechanism case

- LOOP-ROUTE: guidelines/Backlog.md §5

## Why

**Observed.** The review that refused the previous change named the contradiction, and it is in the tree today:
`openspec/specs/shaping-inbox/spec.md:143` reads "proposes a **ranked set of shapes** — at least two distinct
mechanisms the item could be answered by, plus the row that leaves the item as it stands —",
`guidelines/Backlog.md:328` reads "proposes a **set**: at least two distinct mechanisms the item could be reshaped
into, plus a row that leaves it as it stands", and the refused change's own design
(`openspec/changes/archive/2026-12-06-fix-the-reshape-reader-prices-a-set/design.md:18`) reads "**Enumerate.** At
least two distinct mechanisms, plus the row that leaves it as it stands." Against those, the reader's own rule
(`.pi/skills/reshape-issue/SKILL.md:63`) reads "where only one mechanism explains the symptom, the set is that row
and the row that leaves it", and the requirement's own scenarios (`openspec/specs/shaping-inbox/spec.md:157` and
`:165`) read "at least two distinct mechanisms, or a single mechanism and the row that leaves it as it stands" and
"at least two rows explaining the symptom by different mechanisms, or one row and the row that leaves the item as it
stands".

**The mechanism, in one sentence.** The requirement's enumeration sentence states an unconditional count of two
mechanisms, while the reader refuses to pad a set and both of the requirement's own scenarios allow the set to hold
one mechanism beside the leave-it row — so the case the reader and the scenarios both allow is denied by the
sentence that governs them, and no proposal can satisfy the requirement as it stands.

**What the item delivers.** The requirement's enumeration sentence carries the case in the reader's own words — "or
where only one mechanism explains the symptom, that one mechanism" — and the guideline paragraph carries the same
clause, so the three documents that have to agree say the same thing. The reader's three summary sentences (its
front-matter description, section 2's opening and the sentence that refuses a padded set) are aligned to the same
words, and the refused change's design is annotated rather than rewritten: a reversal is recorded, not deleted
(`guidelines/Backlog.md` §14).

**The red test.** `shaping#theOneMechanismCaseIsStated` — a case over the three documents that have to agree, in the
shape the four shaping cases the previous change added already have. On HEAD it fails with the sentence the defect
is:

```
FAIL shaping#theOneMechanismCaseIsStated
  the reader states the case where only one mechanism explains the symptom: 'where only one mechanism explains the symptom' not found in: .pi/skills/reshape-issue/SKILL.md
```

Recorded in `evidence/red-on-head.log` (and `.pi/issue-loop/items/1171/red-round2-on-head.log`), taken
2026-12-06T00:59:45Z with `bash tools/issues/tests/issue-tooling-selftest.sh --case 'shaping#theOneMechanismCaseIsStated'`.
The suite prints a per-case PASS/FAIL tally rather than JUnit XML, so the log is the whole of what the case printed;
`evidence/red-on-head.xml` carries the tally as `tests="1" failures="1"`. The same case passes with the change in
place — `evidence/green-shaping-cases.log`, `evidence/green-shaping-cases.xml` (`tests="1" failures="0"`,
2026-12-06T00:59:54Z) — and the revert-check holds it: the requirement's clause deleted makes the case fail
(`evidence/revert-check-red.log`), restored it passes again (`evidence/revert-check-green.log`).

**Surface.** `./tools/look.sh 'where only one mechanism'` — 8 matches in 3 files: the case file (5 — the new case's
three assertions and its two comments), `guidelines/Backlog.md` (1) and this change's delta (2). The reader's own
three sentences are not in that count, because `tools/look.sh` walks the tree without `.pi/`; they are read at
`.pi/skills/reshape-issue/SKILL.md:3`, `:51` and `:63`. `./tools/look.sh 'at least two distinct mechanisms'` — 11
matches in 7 files, of which the live ones are the case file (2), the requirement (2) and this change's delta (2);
the rest are the refused change's own proposal, delta and evidence, which are a record and are not edited.

surface: 1 case added, 0 rewritten, 0 fixtures realigned — `./tools/look.sh 'where only one mechanism'` (8 matches in
3 files) and `./tools/look.sh 'at least two distinct mechanisms'` (11 matches in 7 files), with the reader's three
sentences read out of `.pi/skills/reshape-issue/SKILL.md`.

**Eligibility.** One root cause (the requirement's enumeration sentence states a count that the reader's own rule and
the requirement's own scenarios do not hold); one change follows, because the clause to be added is already the
reader's and the scenarios' — no new mechanism, no new rule and no new vocabulary — so no design fork is opened and
no recorded decision is reversed; the red case asserts the presence of a named clause rather than "better";
correctness is decidable by the issue tooling's own host suite, with no build and no device; and the delta fits one
capability (`shaping-inbox`) and four live files.
