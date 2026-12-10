# Proposal — the rank rule answers the sheet it clears

- LOOP-ROUTE: guidelines/Backlog.md §5

## What Changes

- **Profile** — `tools/tooling.json` gains `decisionScores.autoAnswer` (`winner`, `delta`, `runnerUpFloor`,
  `outcomes`): the one home of the numbers, optional, so a copy that has not earned the threshold answers as it does
  today.
- **Checker** — `tools/issues/decision-sheet-check.sh` prints one `auto-answer:` verdict line last, `fires` or
  `none — <clause>`, reading the recommended row and the transition the sheet names; its exit code is unchanged.
- **Skills** — `answer-decision` runs the check before the question and answers without `ask_user` where it fires for
  an enabled outcome, recording the rows; `reshape-issue` cites the same key and leaves its rows to the bracket check.
  `references/answer-shape.md` gains the `<!-- recommend: <outcome> -->` line the verdict performs.
- **Cases** — six shell cases in `tools/issues/tests/issue-tooling-cases.sh`, registered in the suite's list and its
  dispatch.

## Why

**Observed.** Issue #1180. A decision sheet carries its options priced on one integer, and that block is the sheet's
own arithmetic: a winner at 8 or above, a runner-up at 4 or above, and a margin of at least 2 says the fork is decided
and the sheet's recommendation is not a judgement any more. Today nothing applies it. The sheet's score block is
checked for self-contradiction — `tools/issues/decision-sheet-check.sh:1` reads the block and names a row outside its
bracket — and then a person is asked anyway, so the rule is applied by eye, in a session whose reading is archived
nowhere and re-derived every time. The shadow record shows the reading was already there and was already reliable:
`answer.sh` writes what the fork would have answered beside the outcome a person chose
(`tools/issues/lib.sh:492`), so the disagreement rate in that class exists and nobody spends it on an answer.

**The mechanism, in one sentence.** The checker ends at `scores: valid rows=<n>`, an exit code and an escalation line
(`tools/issues/decision-sheet-check.sh:92`), so the arithmetic the block already carries has no reader that acts on
it: every sheet, however decided, reaches `ask_user` because the answer path has no way to be told that the sheet
settled the fork itself.

**The red test.** `decisions#theRuleAnswersTheSheetThatClearsIt` and its five siblings in
`tools/issues/tests/issue-tooling-cases.sh:1574` — the base prints `row:` and `scores:` lines for the decisive sheet
and never a verdict (`evidence/red-on-head.log`, `auto-answer lines: 0`), while this tree prints
`auto-answer: fires — A outcome=park points=9 runner-up=5 delta=4` (`evidence/green-cases.log`).

**The numbers come from the shadow record, not from this plan** — that is the reason the threshold is trusted at all,
and the reason the key that holds them is one home (`tools/tooling.json:102`) rather than a constant in the checker
and a sentence in each skill. What this change adds is the reader that acts on them, the tie between the verdict and
the row the sheet recommends, and the line the answer records so a person reproduces the decision.

**Owning requirement.** `decision-queue` — the human lane's answer path. **Owning guideline section:**
`guidelines/Backlog.md` §5, the rules that keep the decision queue answerable.

**What it leaves open.** `continue` stays enabled for nobody: the profile enables `park` and `retire` only, because
those two move the fewest things, and the shadow record has to show no disagreement in a class before it is promoted.
`device` is never a rule outcome — it needs hardware, which no sheet can read.
