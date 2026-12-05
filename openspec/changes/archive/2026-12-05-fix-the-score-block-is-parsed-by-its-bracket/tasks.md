# Tasks — the score block is marked, bracketed, and read by a caller

- LOOP-ROUTE: guidelines/Backlog.md §5

## 1. The reader

- [x] 1.1 Add `tools/issues/decision-sheet-check.sh`: one `awk` pass over the sheet, the marker
      `<!-- decision-scores -->` opening the block, one row of option, points, outcome, anchor, and the four
      brackets — `full` 8–10, `recounts` 6–7, `partial` 4–5, `no` 0–3 — compared with each row's number.
- [x] 1.2 The block is optional: no marker prints `scores: absent — the sheet answers as it stands` and exits `0`; a
      row outside its bracket, with an unknown outcome, a non-integer, a missing anchor or fewer than four columns
      prints `escalates:` naming the row and exits `3`.
- [x] 1.3 Verify: `bash -n tools/issues/decision-sheet-check.sh`, and
      `tools/look.sh 'decision-sheet-check' --path tools/issues/` names the verb and no call from `answer.sh`.

## 2. The shape the sheet is written in

- [x] 2.1 `.pi/skills/answer-decision/references/answer-shape.md`: the option template gains the `Outcome` line, and
      the sheet's last block becomes the marked table of option, points, outcome and anchor.
- [x] 2.2 `.pi/skills/answer-decision/SKILL.md` section 6 gains the same line for the five-line block it describes, and
      section 7
      points the number at the bracket its outcome implies.
- [x] 2.3 `guidelines/Backlog.md` §5 states the outcome word, the marked block and the escalation beside the cases
      that hold them.
- [x] 2.4 Verify: `tools/look.sh 'decision-scores' --path .pi/skills/answer-decision` names `SKILL.md` section 7 and the
      skeleton, `tools/look.sh 'decision-scores'` names §5 and the reader beside them, and `tools/look.sh 'what set it'`
      names only the archived `2026-11-20-the-decision-answer-carries-a-score` and this change's own prose — no live
      file still asserts the old header.

## 3. The cases, red first

- [x] 3.1 `decisions#theScoreBlockIsParsed`, `decisions#aNumberOutsideItsBracketEscalates` and
      `decisions#aSheetWithoutTheBlockStillAnswers` in `tools/issues/tests/issue-tooling-cases.sh`, registered in
      `ISSUES_SHELL_CASES` and in `issues_run_shell_case`.
- [x] 3.2 Rewrite `decisions#everyOptionCarriesAScore` for the marked block and the four columns, and assert the
      option's `Outcome` line in both the rule document and the skeleton.
- [x] 3.3 Verify red on the base: `bash tools/issues/tests/issue-tooling-selftest.sh --case
      'decisions#aNumberOutsideItsBracketEscalates'` — `FAIL`, the reader absent from the base
      (`evidence/red-on-head.log`).
- [x] 3.4 Verify green: the same call for the three cases and the rewritten one — `PASS`
      (`evidence/green-cases.log`).
- [x] 3.5 Revert-check, one mutation: `partial`'s bracket widened to 9–10 in the reader — the red case fails with
      `expected '3', got '0'` (`evidence/revert-check-red.log`); the file restored byte for byte
      (`cmp` against the copy taken before the mutation) and the case green again
      (`evidence/revert-check-green.log`).

## 4. The change's own evidence, then the gate

- [x] 4.1 Copy the logs into `evidence/`, confirm `tools/feature-list/specs.json` already names the capability
      (`decision-queue`, `build-tooling`, not user-visible), and run
      `bash tools/loop/evidence-check.sh openspec/changes/fix-the-score-block-is-parsed-by-its-bracket --root .` — fix
      what it reports (`evidence/evidence-check.log`).
- [x] 4.2 Archive the change with the delta it merges (`openspec archive --yes`), then run the gate **once**:
      `./tools/loop/gate.sh` — the tree it measures is the tree this change left.
