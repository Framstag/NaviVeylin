# Tasks — #1140, a green cut is the item's delivery

## 1. The arm (`tools/loop/run.sh`)

- [x] 1.1 The reviewer-bound branch (`tools/loop/run.sh:2422`) reads the tally the round's tree was measured by
      (`gate_tally_state`) and the `BLOCKING:` lines its report carries (`blocking_findings`), and breaks to the
      landing when the first is `green` and the second is zero; a red or unknown tally, or one blocking finding, falls
      through to the cut exactly as it did. Verification: `run#aGreenCutIsTheItemsDelivery` (green half).
- [x] 1.2 The bound reaches the record: `green_cut_note` is the state's `--note` and a `**The round's bound:**` line of
      the closure's reason, quoting the child's own `LOOP-TIMEOUT` line. Verification: the same case, which reads
      `.items[0].note` and the tracker's closure comment.
- [x] 1.3 No cut is written on a branch the arm lands, and the record keeps `cut-short` as the round's verdict.
      Verification: the same case, which reads the branch's tree and `.items[0].metrics.reviewVerdict`.

## 2. The cases the arm moves (`tools/loop/tests/cases/run-2.sh`, `run-7.sh`)

- [x] 2.1 `run#aReviewerEndedAtItsTurnBoundIsNotARefusal`, `run#aRoundTheRunEndedRecordsItsBound`,
      `run#aReviewRoundBoundIsTheItemsStopClass`, `run#eachChildIsBoundedByItsOwnRolesTurns` and
      `run#eachRoleIsBoundedByItsOwnContext` keep the subject they were written for — a bound-ended round is a cut,
      not a refusal — by handing the run a tally that measured nothing, which is not the green tally this change
      adopts. Verification: the five cases themselves.

## 3. The suite (`tools/loop/tests`)

- [x] 3.1 `run#aGreenCutIsTheItemsDelivery` is declared in `tools/loop/tests/cases/run-8.sh`, in
      `tools/loop/tests/loop-case-index.sh`, with the files it can reach on its `# files:` line. Its second half is
      the round whose report names one finding: `cut`, `bound`, nothing closed, and `review-round-1-cut.md` on the
      branch. Verification: `driver#everyCaseDeclaresTheFilesItCanReach`,
      `driver#theCaseIndexIsItsOwnFile`, the case itself.
- [x] 3.2 `1140.1` in `tools/loop/tests/loop-mutations.sh` makes the arm falsifiable: `if false` in place of the
      green-and-clean test, and the new case fails on `done`. Verification: `tools/loop/tests/loop-mutations.sh
      --only 1140.1` — red with the mutation, green on restore (`evidence/mutation-1140.1.log`).

## 4. The evidence

- [x] 4.1 `evidence/red-on-base.log` — `run#aGreenCutIsTheItemsDelivery` on the tree without the arm.
- [x] 4.2 `evidence/green-on-change.log` — the same case on the change. No JUnit XML is retained for either run: the
      delta quotes no test tally, so nothing in this change resolves a number against one.
- [x] 4.3 `evidence/regression.log` — the five cases of §2, green on the change, so the cut they prove is still the
      cut an item takes.
- [x] 4.4 `evidence/evidence-check.log` — `bash tools/loop/evidence-check.sh <this change> --root .`.
- [x] 4.5 `evidence/measure.log` — the measuring block the change quotes (`LOOP-MEASURE-CHANGE … scenarios=2
      cases=2 unnamed=0`), taken with `tools/loop/measure.sh --change fix-a-green-cut-is-a-delivery`.
