# Design — #1140, a green cut is the item's delivery

## 1. Where the arm sits

The bound a review round ends at is read at `tools/loop/run.sh:2422` (`report_field "$reviewer_report" LOOP-TIMEOUT`).
Everything below that line — `outcome="cut"`, `stop_reason="bound"`, `record_rework_cut "$round"` — is what makes the
item undelivered, and the arm that adopts a green tree is placed **above** it, so the cut is not recorded at all: a
branch the run landed carries no `review-round-<n>-cut.md`, and the next run reads a closed item rather than a cut it
would adopt a second time.

The arm `break`s the review-round loop with `green_cut_note` set, which leaves `outcome` at the `closed` it is
initialised to (`tools/loop/run.sh:2111`). The landing, the closure and the state write below then take the path they
already take for an item whose round answered: `merge_committed_branch` (`tools/loop/run.sh:2653`), the closure's
`status/fixed-by`, and `loop_state done … --review-verdict cut-short`, so the record still says which way the round
ended.

## 2. The two facts the arm reads

Neither is a new field, and neither is a count the round wrote about itself.

- **The tally** is `gate_tally_state "$gate_field"` (`tools/loop/lib.sh:127`), the one predicate every reader of a
  tally uses: `green` when the line carries the counts and they are zero. `red` and `unknown` both leave the cut
  standing, so an item is never closed over a gate nobody read — the reason that predicate exists (#811).
- **The findings** are `blocking_findings "$reviewer_report"` (`tools/loop/evidence.sh:213`), the `BLOCKING:` lines the
  report carries, not the reviewer's own `LOOP-BLOCKING:` count (#1085). A round that ended at its bound having named
  one finding is a round that named something, and nothing is landed over it.

## 3. The bound reaches the record

The closure is where a person reads what happened, and a closure that keeps the bound out of its own account reads as
a review that finished. `green_cut_note` therefore travels twice: as the state's `--note`
(`.items[0].note`), and inside the closure's reason, on a `**The round's bound:**` line of its own, so the tracker's
comment and the run's record say the same sentence. The sentence quotes the child's own `LOOP-TIMEOUT` line, which is
the rule a bound-ended item already follows (`tools/loop/prompts/report.md`): the key that fired and the figure it
reached, never the two bounds in general.

## 4. What the arm is not

- It is not a raised bound: `LOOP_CHILD_TURNS_MAX_REVIEWER` and the reviewer's context bound are untouched.
- It is not a second review: the round is not restarted for it, and `LOOP_REVIEW_RESTART_MAX` still decides whether a
  bound-ended reading is read again first (#918). The arm reads the round the run has already paid for.
- It is not a verdict on the change: `may_close`, the waiver rule (#811) and the red-gate refusal are the arms they
  were, and a green cut that reaches them takes the same answer they give any close.

## 5. The cases

The five cases that prove "a bound-ended round is a cut, not a question" model a run whose gate passed, which is
exactly the tree this change now delivers. Their subject is the cut, so each hands the run a tally that measured
nothing (`STUB_GATE_REPORT='LOOP-GATE: skipped (no gate configured)'`): `unknown` is not `green`, the arm stands down,
and the assertion they were written for is unchanged. The green arm has its own case,
`run#aGreenCutIsTheItemsDelivery`, with both halves in it — the green round that closes, and the same round with one
`BLOCKING:` line that stays cut — and the mutation record `1140.1` makes the arm falsifiable.
