# Tasks — the rank rule answers the sheet it clears

- LOOP-ROUTE: guidelines/Backlog.md §5

## 1. The one home of the numbers

- [x] 1.1 Add `decisionScores.autoAnswer` to `tools/tooling.json` — `winner`, `delta`, `runnerUpFloor`, `outcomes` —
      with the comment that states what each number means, that `park`/`retire` are the first enablement, and that an
      absent section answers nothing (D1).
- [x] 1.2 Verify: `jq -e .decisionScores.autoAnswer tools/tooling.json` prints the four values.

## 2. The reader that acts on them

- [x] 2.1 `tools/issues/decision-sheet-check.sh` reads the profile (`--profile`, `$ISSUES_PROFILE`, or the tree's own
      `tools/tooling.json`) and prints one `auto-answer:` verdict line last, without changing the exit code (D2, D3).
- [x] 2.2 The verdict is `fires` only where the block agrees with itself, the recommendation names the winning row,
      the outcome is enabled, the winner clears `winner`, the runner-up reaches `runnerUpFloor` and the margin reaches
      `delta`; every other reading is `none — <clause>` naming what it read (D4, D5, D8).
- [x] 2.3 Verify: `bash -n tools/issues/decision-sheet-check.sh`, and the two evidence sheets print the verdicts in
      `evidence/red-on-head.log` and `evidence/green-cases.log`.

## 3. The sheets and the skills that write them

- [x] 3.1 `references/answer-shape.md` carries `<!-- recommend: <continue|device|park|retire> -->` under the
      recommendation, and says what the block's last line is.
- [x] 3.2 `.pi/skills/answer-decision/SKILL.md` runs the checker before the question, answers without `ask_user` where
      it fires for an enabled outcome, records the rows in the decision text, and cites the profile key rather than a
      number (D6, D7).
- [x] 3.3 `.pi/skills/reshape-issue/SKILL.md` cites the same key and says the rule answers an answer sheet, not a
      filing sheet, so only the bracket check bears on its rows.

## 4. The cases, and their registration

- [x] 4.1 Six cases in `tools/issues/tests/issue-tooling-cases.sh`: fires, short margin, padded contender, held-back
      outcome, a recommendation naming another row, a profile with no section — plus the existing
      `decisions#aSheetWithoutTheBlockStillAnswers` as the seventh scenario.
- [x] 4.2 Register all six in `ISSUES_SHELL_CASES` and in the `issues_run_shell_case` dispatch, so `--list` declares
      them and `tools/check-case-names.sh` resolves the names the delta spec cites.
- [x] 4.3 Verify red on the base: the HEAD checker prints `auto-answer lines: 0` for both evidence sheets
      (`evidence/red-on-head.log`).
- [x] 4.4 Verify green: the six cases `PASS` and both sheets print their verdicts (`evidence/green-cases.log`).

## 5. The change's own evidence, then the gate

- [x] 5.1 Confirm the capability `decision-queue` exists and owns the answer path, and run
      `bash tools/loop/evidence-check.sh openspec/changes/fix-the-rank-rule-answers-the-sheet-it-clears`
      (`evidence/evidence-check.log`).
- [x] 5.2 Run the project's gate once, detached, and copy what it produced into `evidence/` as it stands.
