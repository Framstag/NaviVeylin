# Tasks — the reshape reader prices a set

- LOOP-ROUTE: guidelines/Backlog.md §5

Round 1's review refused the first attempt where the old rule survived outside section 2 — the skill's own
front-matter description, the step that presents the proposal, and the first scenario's outcome clause. Tasks 2.4,
2.6, 2.7 and 3.4 are those three places, plus the description; every one of them is closed here.

## 1. The cases, red first

- [x] 1.1 Add `case_shaping_theSetCarriesTwoDistinctMechanisms`, `case_shaping_everyRowIsPricedByTheRubric`,
      `case_shaping_theDuplicateRowIsDecidedMechanically` and `case_shaping_theSetIsScoredInTheQueuesBlock` to
      `tools/issues/tests/issue-tooling-cases.sh`, each a prose assertion over
      `.pi/skills/reshape-issue/SKILL.md` — the shape the three existing `case_shaping_*` cases already have.
- [x] 1.2 Register the four names in `ISSUES_SHELL_CASES` (`:119-127`) and in the dispatcher (`:311-320`), so
      `--list` names them and `check-case-names.sh` sees one name per case.
- [x] 1.3 Verified red on the base commit `6977e368`: all four fail against HEAD's
      `.pi/skills/reshape-issue/SKILL.md`, each quoting the phrase it did not find —
      `evidence/red-on-head.log`, `evidence/red-on-head.xml` (`tests="4" failures="4"`, 2026-12-06T00:29:05Z).

## 2. The reader

- [x] 2.1 `.pi/skills/reshape-issue/SKILL.md` section 2 becomes the enumeration obligation: at least two distinct
      mechanisms plus the row that leaves the item as it stands, with the two existing forms kept as the row forms
      and the "differ only in wording are one shape" clause refusing a padded set.
- [x] 2.2 A new section 3 prices every row by the rubric — `proven cause`, `cost` (with `rounds to land`),
      `residue`, `duplicate` — and names the three commands the duplicate column is decided by
      (`tools/issues/duplicates.sh --dry-run --json`, `issues_core Fingerprint`, `tools/issues/list.sh --id N`),
      with `nvid` as the marker a citation resolves through.
- [x] 2.3 A new section 4 scores the set in the block `tools/issues/decision-sheet-check.sh` parses
      (`<!-- decision-scores -->`, `| option | points | outcome | anchor |`, the four outcomes and their brackets),
      with the leave-it row scored on the same scale and the sheet named as a scratch file, not a tracker write.
- [x] 2.4 The sections after it take their new numbers (5, 6, 7).
- [x] 2.5 The front-matter description states the set, the rubric and the block instead of "either the single
      mechanism the item lacks or the children it splits into".
- [x] 2.6 The step that presents the proposal (section 6) names the set, its rows, their points and its block,
      instead of "the one mechanism or the children".
- [x] 2.7 Verified: the seven `shaping#*` cases are green — the four new ones in
      `evidence/green-shaping-cases.log`, and the three that hold the reader already
      (`theConsumerProposesFromTheItemsOwnStatement`, `theConsumerWritesNothingBeforeTheOwnerChooses`,
      `theApprovedReshapeLeavesThroughTheExistingWriters`) run individually green, including the sentence
      "it writes nothing before the owner chooses".

## 3. The prose that owns the rule

- [x] 3.1 `guidelines/Backlog.md` §5: the sentence at `:328` states the set, the rubric (with `rounds to land`), the
      duplicate column read from `duplicates.sh` and the `nvid` markers, and the block the queue's sheets are
      checked by; the capability line is unchanged.
- [x] 3.2 `openspec/specs/shaping-inbox/spec.md` — not edited here: the delta in this change
      (`specs/shaping-inbox/spec.md`) is the edit the archive merges, and it is the MODIFIED requirement with the
      rubric, the duplicate column, the block and the first scenario's outcome clause restated as the set.
- [x] 3.3 Verified after the delta merges: `tools/look.sh 'one mechanism'` names no live file outside the skill's
      own row forms, the case that asserts them, the delta's own prose and the archived records.

## 4. Falsification

- [x] 4.1 One mutation on `.pi/skills/reshape-issue/SKILL.md` — the `<!-- decision-scores -->` line deleted — with
      `shaping#theSetIsScoredInTheQueuesBlock` red on the assertion it fails (`the set ends in the marked block, so a
      caller finds it: '<!-- decision-scores -->' not found`), the file restored byte for byte (`cmp` says so), and
      the case green again: `evidence/revert-check-red.log`, `evidence/revert-check-green.log`.
- [x] 4.2 The whole guard re-checked against the base: all four cases red with HEAD's SKILL.md in place and green
      with the change's, the file restored byte for byte between the two runs (`evidence/red-on-head.log`,
      `evidence/green-shaping-cases.log`).

## 5. Completion, before the gate

- [x] 5.1 The case output, the red XML, the falsification pair and `measure.log` are in this change's `evidence/`
      and in `.pi/issue-loop/items/1171/`.
- [x] 5.2 `bash tools/loop/evidence-check.sh <this change> --root .` reports nothing, and this change's ids are
      classified in `tools/feature-list/specs.json`.
- [x] 5.3 `bash tools/check-change-readiness.sh openspec/changes/<this change>` prints `LOOP-CHANGE-READY: ok`.
- [x] 5.4 Archived with `openspec archive --yes`, then the gate once — its `LOOP-GATE:` line is in the worker's
      report and on disk at `.pi/issue-loop/items/1171/gate.log`.

Measured before the plan: `paths=3 insertions=145 deletions=17` against base `6977e368`
(`evidence/measure.log`), on the three files this change writes — the skill, the guideline and the cases.
