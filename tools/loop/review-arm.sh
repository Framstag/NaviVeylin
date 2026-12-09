#!/usr/bin/env bash
# review-arm.sh — the review phase's arm, sourced by the entry the way `gate-arm.sh` and
# `worktree-arm.sh` are. What lives here is what the *entry* does around the review children: the round's
# own child, the retry a silent cut buys, and the restart a bound-cut reading gets (issues #224, #918).
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/loop/lib.sh
source "$here/lib.sh"
# shellcheck source=tools/loop/evidence.sh
source "$here/evidence.sh"
# shellcheck source=tools/loop/child.sh
source "$here/child.sh"

# ── the round's child, its retry and the restart a bound bought (issues #224, #918; lifted by #1292) ─────
#
# The child below is started, read and then possibly started again, and only the three things a round needs are
# read after it: the deadline the run's own clock wrote, the timeout a bound wrote, and whether the report is an
# answer at all. A round cut on its way to the file is asked once more — the transport, not the reviewer — and a
# round a bound ended is restarted in a fresh session when the restart budget allows and the clock has not passed.
# The entry keeps the step record and the round's guards; what it reads back is `$review_cut_twice`, because a
# round that answered nothing twice ends the rounds and not the item.
review_round_child() { # reads $round, $correction_scope, $review_inputs, $review_restart_section; sets the report,
                      # the deadline and the timeout line, and $review_cut_twice
  reviewer_deadline=""
  reviewer_timeout_line=""
  while :; do
    render_reviewer_prompt "$reviewer_prompt" "$correction_scope" "" "$review_inputs" "$review_restart_section"
    run_child "$reviewer_prompt" "$reviewer_report"
    # A reviewer is a child too, and the run's own deadline can end it as it can end the item's worker (issue
    # #674): the clock is the run's budget, so the round was cut rather than refused, and the item waits for
    # the next run instead of being asked about. Read here, before the retry, because a retry started past the
    # deadline is a second child the same clock would only have to end.
    reviewer_deadline=$(report_field "$reviewer_report" LOOP-DEADLINE 2>/dev/null || true)
    # An answer cut on its way to the file decides nothing, and it is not a reviewer that stayed quiet either
    # (#224): it is the run's own transport, so the round is asked once more instead of the item being blocked.
    # A round the run itself ended already says so in its report (`LOOP-TIMEOUT`), so only a silent cut is
    # retried — a timeout is read exactly as it was.
    if [ -z "$reviewer_deadline" ] && [ -z "$(report_field "$reviewer_report" LOOP-TIMEOUT)" ] &&
      ! answer_complete "$reviewer_report" '^VERDICT: (PASS|FAIL)'; then
      loop_emit review-answer-cut-retry round="$round" last="$(last_line "$reviewer_report")" --stderr
      review_replaced_report="$reviewer_report"
      reviewer_report="$item_dir/reviewer-report-$round$review_attempt-retry.md"
      render_reviewer_prompt "$item_dir/reviewer-prompt-$round$review_attempt-retry.md" "$correction_scope" "" \
        "$review_inputs" "$review_restart_section"
      run_child "$item_dir/reviewer-prompt-$round$review_attempt-retry.md" "$reviewer_report"
      reviewer_deadline=$(report_field "$reviewer_report" LOOP-DEADLINE 2>/dev/null || true)
      if [ -z "$reviewer_deadline" ] && [ -z "$(report_field "$reviewer_report" LOOP-TIMEOUT)" ] &&
        ! answer_complete "$reviewer_report" '^VERDICT: (PASS|FAIL)'; then
        # Twice is not a hiccup the run can wait out: the round has no verdict at all, so the block says that
        # instead of naming a refusal no reviewer made, and it records no failed review on the branch — a
        # later run must not be told the reviewer refused this change.
        review_verdict="cut-short"
        block unanswered "the reviewer's report was cut short twice — the round $round answer never arrived, so no reviewer refused this change"
        review_cut_twice=1
        break
      fi
    fi
    # A **bound** ended this round, and the round is what the bound ended — not the item (issue #918). The run
    # restarts the reading in a fresh session on the input the cap already bounded, hands it what the cut round
    # wrote, and only a second bound is the item's cut. `LOOP_REVIEW_RESTART_MAX` is the ceiling and the run's
    # own deadline is the other: a restart begun past the clock is ended on its first second and the reason a
    # reader gets would be the clock's rather than the bound's.
    reviewer_timeout_line=$(report_field "$reviewer_report" LOOP-TIMEOUT)
    if [ -n "$reviewer_timeout_line" ] && [ -z "$reviewer_deadline" ] &&
      [ "$review_restarts_used" -lt "$review_restart_max" ] && review_restart_before_deadline; then
      review_restarts_used=$((review_restarts_used + 1))
      review_restart_note "round $round" "$reviewer_timeout_line" "$reviewer_report"
      review_restart_section=$(review_restart_scope "$reviewer_report" "$reviewer_timeout_line" \
        "round $round after the gate" "${pre_gate_report:-}")
      progress note "#${issue} restarts review round $round in a fresh session: the run ended it at $reviewer_timeout_line, and the findings it had written are handed to the restart"
      review_replaced_report="$reviewer_report"
      reviewer_report="$item_dir/reviewer-report-$round-restart.md"
      reviewer_prompt="$item_dir/reviewer-prompt-$round-restart.md"
      review_attempt="-restart"
      continue
    fi
    break
  done
  return 0
}
