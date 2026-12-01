# Fix: a review round the reviewer's bound ended on a green gate is the item's delivery

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7c

## Why

**Observed.** `tools/loop/run.sh` reads a reviewer that ended at one of its spend bounds as an item the run did not
deliver: the round is recorded cut (`record_rework_cut`, `tools/loop/child.sh:850`) and the item stays open, although
its gate passed and its branch is ahead of the base and not behind it. Measured on 2026-11-30, three times in one
afternoon, each with the same shape: #1137's gate line was green (`failures=0` and `errors=0` over its full suite) and its
reviewer ended at `LOOP_CHILD_TURNS_MAX_REVIEWER` after 81 turns on a 428-line diff, leaving a 2-line report; #1131 had the same
shape; #1129's diff was 18 020 lines. All three were landed and closed by hand afterwards — three manual merges for
work that was finished and proven.

**What the item delivers.** The cut arm reads the two facts the round already holds — the tally its tree was measured
by, and the `BLOCKING:` lines its report did or did not write — and adopts a green cut: a green tally with no
blocking finding lands the branch and closes the item (`status/fixed-by`) with the reviewer's bound named in the
closure, the same path an adopted branch takes today. A cut whose tally is red or unknown, or whose report carries a
`BLOCKING:` line, keeps the current behaviour exactly: recorded, item open, attempt spent.

**Bound it does not claim.** It does not raise a bound, does not land a red gate, and does not close an item whose
review named a finding. It does not claim the review was adequate — only that "the reviewer ran out of turns on a
green tree" is a delivered item, not an undelivered one.

## What Changes

- `tools/loop/run.sh` — the reviewer-bound arm reads `gate_tally_state` and `blocking_findings`; a green tally with no
  blocking finding breaks to the landing instead of recording the cut, and the bound travels into the item's note and
  the closure comment.
- `tools/loop/tests/cases/run-8.sh`, `tools/loop/tests/loop-case-index.sh` — `run#aGreenCutIsTheItemsDelivery`, both
  halves of the rule in one case.
- `tools/loop/tests/cases/run-2.sh`, `tools/loop/tests/cases/run-7.sh` — the five cases that prove a bound-ended round
  is a cut hand the run a tally that measured nothing, so the cut they assert is still the cut an item takes.
- `tools/loop/tests/loop-mutations.sh` — record `1140.1`, the arm applied as `if false`.
- `openspec/specs/agent-issue-loop/spec.md` — the added requirement and its two scenarios.

## Guard

The five cases that read a bound-ended review round as the item's cut keep their subject and their assertions; each
now hands the run a tally that measured nothing, because the arm this change adds reads a *green* one
(`run#aReviewerEndedAtItsTurnBoundIsNotARefusal`, `run#aRoundTheRunEndedRecordsItsBound`,
`run#aReviewRoundBoundIsTheItemsStopClass`, `run#eachChildIsBoundedByItsOwnRolesTurns`,
`run#eachRoleIsBoundedByItsOwnContext`). The new arms are the two scenarios of the delta:
`run#aGreenCutIsTheItemsDelivery`. `run#recordsAFailedReviewOnTheBranch` stays green.
--- /dev/null
