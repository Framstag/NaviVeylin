# Fix: the score block is marked, bracketed, and read by a caller

- LOOP-ROUTE: guidelines/Backlog.md §5

## Why

**Observed.** The sheet ends in a score table whose columns are `option | name | points | what set it`
(`.pi/skills/answer-decision/references/answer-shape.md`, the `## The score (0–10, the last block)` block). Nothing
in it names *which of the four outcomes* an option implies, and nothing marks the block, so a caller that wants the
numbers has to find "the last table" by shape and then trust a number that may contradict the sheet's own columns:
`SKILL.md` section 7 says so in prose ("a number that disagrees with the sheet's own columns is a defect of the sheet, and
the number changes, not the columns") and `openspec/specs/decision-queue/spec.md` "An option carries a score, and the
deltas between options are readable" states the same, but no case and no reader decides it — the only assertions are
prose greps over the skill (`tools/issues/tests/issue-tooling-cases.sh:1380`,
`case_decisions_everyOptionCarriesAScore`).

**The mechanism, in one sentence.** The score is stated twice — once in the option block as "does it solve it" and
once in the sheet's last table as a number — with no shared vocabulary and no marked block, so the agreement between
them is a rule a reader of the prose is asked to keep, and `tools/issues/` owns no verb that can decide it.

**What the item delivers.** One `outcome` line per option in the skeleton (one of `full`, `recounts`, `partial`,
`no`); the sheet's last block marked by the line `<!-- decision-scores -->` above a table of
`option | points | outcome | anchor`; and `tools/issues/decision-sheet-check.sh`, which reads that block and compares
each row's points with the bracket its own outcome implies — a row outside it makes the sheet invalid and escalates
the item instead of answering it. A sheet carrying no block is answered exactly as it stands.

**The red test.** `decisions#aNumberOutsideItsBracketEscalates` (a sheet whose `partial` row carries `9`, inside
`full`'s bracket and outside `partial`'s 4–5) — red on the base commit `1fb7b097`:

```
a number outside its own bracket makes the sheet invalid: bash: …/tools/issues/decision-sheet-check.sh: Datei oder
Verzeichnis nicht gefunden: expected '3', got '127'
FAIL decisions#aNumberOutsideItsBracketEscalates
```

Recorded in `evidence/red-on-head.log` (and `.pi/issue-loop/items/1166/red-on-head.log`), taken 2026-12-05T23:52:35+01:00
with `bash tools/issues/tests/issue-tooling-selftest.sh --case 'decisions#aNumberOutsideItsBracketEscalates'` — the
reader the case drives does not exist on the base, which is also why its two siblings
(`decisions#theScoreBlockIsParsed`, `decisions#aSheetWithoutTheBlockStillAnswers`) are red there. The suite prints a
per-case PASS/FAIL tally rather than JUnit XML; the log is the whole of what the case printed.

**Surface.** `./tools/look.sh 'what set it'` — 4 matches in 3 files, all of them the *archived* change
`2026-11-20-the-decision-answer-carries-a-score` (a record, not realigned); **0 live files** still assert the old
header. `./tools/look.sh 'what set it|answer-shape|decision_reader_body|everyOptionCarriesAScore'` — 106 matches in
74 files, of which the rule's own home is six: `.pi/skills/answer-decision/SKILL.md` sections 6 and 7,
`.pi/skills/answer-decision/references/answer-shape.md` (the skeleton), `guidelines/Backlog.md` §5,
`openspec/specs/decision-queue/spec.md`, `tools/issues/tests/issue-tooling-cases.sh` (16 matches) and the new
`tools/issues/decision-sheet-check.sh`; the rest is archived evidence logs, which are a record and are not edited.

surface: 3 cases added, 1 rewritten, 0 fixtures realigned.

**Eligibility.** One root cause (the score has no shared vocabulary with the columns it is read off, and no reader
decides the agreement); one change follows, since the four outcomes are exactly the brackets the rubric's six anchor
rows already state, so no option is created and no recorded decision is reversed; the red case asserts a number
(a row's points against its bracket) rather than "better"; correctness is decidable by a host case with no device.
