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

# ── the tier the round's diff was owed a reader for (issue #1359) ──────────────────────────────────────────────
#
# The review appetite is not one setting for every diff: `tools/review-tiers.tsv` declares which paths cost enough to
# get wrong that a reader must read them, and `tools/check-review-tier.sh` classifies the round's own diff through it.
# The arm records the tier it read beside the round, so the item's report says whether the round was owed or was given
# to a diff that owed no reader. The obligation is *recorded* here and never enforced: refusing the phase the run is
# already inside spends the item to save a round, and the check's own refusal lives where a diff is offered for review.
review_round_tier() { # reads $diff_base, $round; records the diff's tier beside the round
  local root="${LOOP_ROOT:-$(cd "$here/../.." && pwd)}" tier="-" paths=0 file
  file=$(mktemp "${TMPDIR:-/tmp}/review-tier.XXXXXX") || return 0
  git -C "$root" diff --name-only "$diff_base" 2>/dev/null > "$file" || : > "$file"
  paths=$(grep -c . "$file" || true)
  tier=$(bash "$root/tools/check-review-tier.sh" --root "$root" --paths "$file" --max-tier 2>/dev/null) || tier="-"
  rm -f "$file"
  [ -n "$tier" ] || tier="-"
  loop_emit review-tier round="$round" tier="$tier" paths="$paths"
}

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
        step_classify unanswered review-cut-twice round="$round"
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


# ── the two write guards (issues #274, #276, #285, #286; lifted by #1296) ──────────────────────────────────
#
# The reviewer wrote in the tree it reads, so it cannot have been the reviewer: `read_only` compares the digest
# before and after the round. The project's own tree is read as well by the child's own run (the in-time
# reading), and it is not the reviewer's either — but it is not only the reviewer's to change either: a write the
# run can tie to this reviewer's own tree, or any difference at all in a run that declared the tree exclusive
# (`--strict-outside-write yes`), discards the round; anything else is recorded and the round stands.
#
# Both exits mean the same thing, and that is why the guards are one unit: leave the round's loop and let the
# entry read the verdict just written. A `return` from this function leaves that loop, so the two `break`s are
# `return 0` — the shape the bound arms (#1297) cannot share, because one of their exits skips a write.
review_write_guards() { # reads $read_only, $before, $after, $outside_write_note; sets the verdict and the block
  #   and returns 0 in every case: leaving the function is leaving the round's loop.
    if [ "$read_only" = "on" ] && [ "$before" != "$after" ]; then
      # The reviewer wrote in the tree it reads, so it cannot have been the reviewer: the round is discarded (D3).
      review_verdict="reviewer-wrote"
      step_classify reviewer-wrote review-round
        return 2
    fi
    # The project's own tree is read as well, by the child's own run (the in-time reading), and it is not the
    # reviewer's either — but it is not only the reviewer's to change either (#274, #276, #285, #286): a write
    # the run can tie to the reviewer's own tree, or any difference in a run that declared the tree exclusive,
    # discards the round; anything else is recorded and the round stands.
    if outside_write_decides; then
      review_verdict="reviewer-wrote"
      step_classify outside-write review-round outside_write_note="$outside_write_note" outside_write_attributed="$outside_write_attributed"
        return 2
    elif [ -n "$outside_write_note" ]; then
      loop_state step A --name outside-write-review-$round --status ok --note "$outside_write_note" >/dev/null 2>&1 || true
      progress note "$outside_write_note"
    fi
  return 0
}


# ── the three bounds a round can end at, and the green cut (issues #674, #686, #784, #829, #1140; #1297) ──
#
# A **bound** ended this round, and the round is what the bound ended — not the item (#918). The run's deadline, the
# child's own turn bound (#686, #784) and the step's timeout line each write their own verdict and the reason the
# record keeps; the restart a bound buys is the round's child's business (#1292's arm).
#
# The green cut (#1140) is part of this arm and not a unit beside it: a bound that ends the reading of a tree the gate
# passed, with no `BLOCKING:` line, is the item's delivery — and its exit leaves *before* `outcome="cut"` is written,
# so the entry's code after the loop decides the delivery. `break` and `return 0` are the same edge here (the loop is
# this function); they are not the same *place*, and that is why the arm and the delivery were lifted together.
review_bound_arms() { # reads the round report, the gate field and the entry flags; sets the verdict, the cut
  #   reason and the green-cut note, and returns 2 on every path — the entry goes on to read the verdict.
    if [ -n "$reviewer_deadline" ]; then
      deadline_claim="$reviewer_deadline"
      review_verdict="deadline"
      outcome="cut"
      # The run's own deadline is a bound it enforces, so the item carries the class a bound leaves on it — and no
      # key, because a clock is not a value `loop.conf` records (the run's item #898).
      stop_reason="bound"
      record_cut_round "$round"
      blocked_reason="the run's deadline passed while the reviewer of round $round was running — the round was cut, not refused, so the change is left for the next run"
      # …and, when this reading is the restart of a round the run had already cut, what both readings wrote (issue
      # #987). The restart was handed the first reading's findings in its prompt and wrote none of them down, so a
      # person who takes the kept patch has no account of the change at all unless this file exists. The reading this
      # attempt stands in place of is the one the run had in hand before it named this one — `<round>-restart.md`
      # when the restart's own answer was cut on its way to the file, the round's first attempt when it was not (issue
      # #1045) — and not a name derived from this report's.
      review_findings_file=$(review_findings_for_double_cut "$item_dir" "$reviewer_report" "$review_replaced_report" || true)
        return 2
    fi
    # The child's own turn bound ends a child the same way (`LOOP_CHILD_TURNS_MAX_<ROLE>`, issues #686 and #784), and
    # so does the item's context bound (`LOOP_ITEM_CONTEXT_MAX`, issue #760), and a round they ended has no answer to
    # read: the transcript carries `LOOP-TIMEOUT` and no `VERDICT:` line. Reading that silence as
    # a refusal named a reviewer that refused nothing and bought a rework worker for it — measured on item #51,
    # whose round 1 ended at the turn bound (250 turns then) and whose record the report would otherwise count as a refusal
    # (issue #247, review round 2). The round is cut, as the twice-cut path below records it, so the item waits
    # for the next run and a rate counts it as undecided. The reason it leaves names the bound and the figure it
    # reached, quoted from that same transcript line, so the two bounds are not offered in place of the one that
    # fired (issue #829).
    reviewer_timeout_line=$(report_field "$reviewer_report" LOOP-TIMEOUT)
    if [ -n "$reviewer_timeout_line" ]; then
      review_verdict="cut-short"
      # A bound that ends the reading of a tree the gate passed, with no finding named, is the item's delivery and
      # not its loss (issue #1140): three rounds of one afternoon ended exactly this way — #1137 with
      # `LOOP-GATE: tests=1347 failures=0 errors=0` — and each of the three was landed and closed by hand, for 10
      # to 15 minutes of a person's attention apiece. The two facts are already here: the tally the round's tree
      # was measured by, and the `BLOCKING:` lines the report did or did not write (the findings, #1085, of which
      # `LOOP-BLOCKING:` is only the reviewer's own count). Nothing here raises the bound, lands a red gate or
      # closes an item whose review named something: a red or unknown tally, or one `BLOCKING:` line, keeps the
      # cut below exactly as it stands.
      green_cut_blocking=$(blocking_findings "$reviewer_report" 2>/dev/null || true)
      # …and the reading a restart replaced, because a restart *replaces* the report this round is read from
      # (`review_replaced_report`, set where the restart begins): a first reading that named a `BLOCKING:` line and ended
      # at its bound, followed by a restart that ended at its bound writing none, is not the item's delivery — the
      # finding was named and nothing answered it. The double-cut path below treats the two reports the same way for the
      # same reason (issue #1140, review round 1).
      if [ -n "${review_replaced_report:-}" ]; then
        green_cut_blocking=$(( ${green_cut_blocking:-0} + $(blocking_findings "$review_replaced_report" 2>/dev/null || echo 0) ))
      fi
      if [ "$(gate_tally_state "$gate_field")" = green ] && [ "${green_cut_blocking:-0}" -eq 0 ]; then
        green_cut_note="the reviewer of round $round ended at one of its spend bounds and named no BLOCKING: finding, so the tree it read is the item's — $reviewer_timeout_line"
          return 2
      fi
      outcome="cut"
      # The round the run ended is the item's own cut, with the class the bound leaves on it (the run's item #898): `bound`
      # reaches the record through the field a child's ending does, and the key is read from the round's fields below
      # — this write is the class, that one is the figure.
      stop_reason="bound"
      record_cut_round "$round"
      blocked_reason="the run ended the reviewer of round $round at one of its spend bounds — $reviewer_timeout_line — the round was cut, not refused, so the change is left for the next run"
      # The round's own ending, recorded where a reader can count it (issue #923): beside the class the item now
      # carries, the bound travels in the round's own field — its number, its key and the figure it reached.
      # …and what the two readings of a round the run cut twice wrote (issue #987), for the reason the arm above
      # states: the second bound is the item's cut, and what ended it leaves no answer to read. The reading this
      # attempt stands in place of is the caller's, for the reason the arm above states as well (issue #1045).
      review_findings_file=$(review_findings_for_double_cut "$item_dir" "$reviewer_report" "$review_replaced_report" || true)
      round_bound_round="$round"
      round_bound_line=$(bound_key_value "$reviewer_timeout_line")
      round_bound_key="${round_bound_line%% *}"
      round_bound_value="${round_bound_line##* }"
        return 2
    fi
  return 0
}


# ── what a round's answer means (issues #205, #262, #975, #977; #1294) ────────────────────────────────────
#
# The word on the verdict is not what decides: the report's blocking count is. A `VERDICT: PASS` with a non-zero
# count contradicts itself and is read as a refusal, and a refusal with a zero count is a pass whose notes are
# recorded. A report with no count line keeps the older reading, so an old-shaped review never passes.
#
# A round that answered is written on the branch as the answer to the round it announced; a refusal's answer *no*
# is written beside it, and the refusal the run records on the way out is the same record — not a second one.
#
# Three exits leave the rounds loop — a pass, a notes-only answer that is the item's last word, and a refusal that
# names no finding — so all three hand back 2, which the entry breaks the rounds on (the verdict handling stands
# inside that loop). The fourth path returns 0 and the entry goes on to the rework the refusal buys (#1190's).
review_verdict_of() { # reads $reviewer_report, $review_worker_report, $change, $round; sets the verdict, the
#   blocking count, the notes and the route divergence; returns 2 when the rounds are over.
  blocking=$(blocking_count "$reviewer_report")
  if [ "$(report_verdict "$reviewer_report")" = PASS ] &&
    { [ -z "$blocking" ] || [ "$blocking" -eq 0 ]; }; then
    review_verdict="PASS"
  elif [ -n "$blocking" ] && [ "$blocking" -eq 0 ]; then
    review_verdict="NOTES"
  fi
  # The round's answer has arrived, so the two routes it carries can be compared (issue #977): the worker's line and
  # the reading set the reviewer derived with `check-rule-routes.sh --diff`. They were never compared, so a change
  # written against one guideline section and graded against another passed with the misroute invisible. The
  # difference is recorded beside the round and printed by the report, and it decides nothing — no arm below reads
  # it, exactly as no arm reads `metrics.gateRepeat` or `metrics.repeatReads`.
  route_divergence=$(loop_route_divergence "$review_worker_report" "$reviewer_report")
  # A round that answered is written on the branch as the answer to the round it announced (#262), and the
  # answer *no* is written here beside it (#975). The refusal used to be written after the loop, where only the
  # last round is known, so a round that refused and was then repaired left its announcement and nothing else —
  # 62 of the archive's 156 first rounds could not say they had refused. The write the run makes when it ends on
  # a refusal stays (`record-review-failure` on the way out): it is the same record, and a round already written
  # here is not written a second time. See `worktree.sh`'s `record-review-failure`.
  if [ "$review_verdict" = "PASS" ] || [ "$review_verdict" = "NOTES" ]; then
    if [ -n "$change" ]; then
      bash "$LOOP_DIR/worktree.sh" record-review-round "$issue" "$change" "$round" passed >&2 ||
        loop_emit review-answer-unrecorded round="$round" change="$change" --stderr
    fi
  elif [ -n "$change" ]; then
    bash "$LOOP_DIR/worktree.sh" record-review-failure "$issue" "$change" "$round" >&2 ||
      loop_emit review-refusal-unrecorded round="$round" change="$change" --stderr
  fi
  if [ "$review_verdict" = "PASS" ]; then
      return 2
  fi
  if [ "$review_verdict" = "NOTES" ]; then
    review_notes_text=$(review_notes "$reviewer_report")
      return 2
  fi
  # The round after a refusal is owed by a report that **named** a finding (issue #1085). The count above is the
  # reviewer's claim about its own grading; the `BLOCKING:` lines are the findings, and a finding is the one thing
  # a worker pass can act on. Every `VERDICT: FAIL` report in the archive carries one, at line start or wrapped in
  # the emphasis #1042's round 1-restart and #999's round 2 write theirs with, and the count says nothing about
  # whether the line is there. Measured over the archive: in the window from 2026-11-24 the reviewer is 12
  # sessions and 63.7 Mtok and 8 of those sessions end at exactly `LOOP_CHILD_TURNS_MAX_REVIEWER` turns with no
  # refusal in any of them, so the bound ends the reading and not the item. A refusal that names nothing is
  # therefore the item's last round: the refusal, the block and the escalation stay as they are, and the round
  # nobody owed is written on the item rather than paid for — a round that is skipped in silence is a lie about
  # the run.
  if [ "$(blocking_findings "$reviewer_report")" -eq 0 ]; then
    refusal_named_nothing="the round $round refused the change and named no finding — no BLOCKING: line for the count it states — so the run takes no round after it: a person reads the report and decides"
      return 2
  fi
  # The findings this round wrote, and round 1's kept for the comparison an earned round makes (issue #1090).
return 0
}


# ── the rounds a refusal earns (issues #186, #187, #245, #1090; #1190) ──────────────────────────────────────
#
# A corrective refusal earns one more round, once: a reviewer that says "nothing here adds a claim" has answered the
# question its FAIL otherwise leaves open, so that round exists only to decide on the findings the refusing round
# wrote — it is handed the refused round's own diff as the base and the report, not the whole change again.
#
# And a finding that moved earns one more: round 2 that named a `BLOCKING:` line round 1 did not is a rework a
# worker can still act on (#1090), while a round the bound ended names nothing and buys none. A round that earns
# neither ends the rounds, so this arm hands back 2 for the entry to break on — the verdict handling and the rework
# below stand inside that loop.
review_extra_rounds() { # reads $round, $round_cap, $reviewer_report and the round counters; sets the findings, the
#   cap and the scope the next round reads; returns 2 when no round is earned.
  round_findings=$(blocking_finding_lines "$reviewer_report")
  if [ "$round" -eq 1 ]; then
    round1_findings="$round_findings"
  fi
  if [ "$round" -ge "$round_cap" ]; then
    # A corrective refusal earns one more round, once: a reviewer that says "nothing here adds a claim" has
    # answered the question its FAIL otherwise leaves open (#186, #187). That round exists only to decide the
    # findings the refusing round wrote, so it is handed the correction round — the refused round's own HEAD
    # as the diff's base — and the refusing report, rather than the whole change again (#245).
    corrections_only=$(report_field "$reviewer_report" LOOP-CORRECTIONS-ONLY)
    if [ "$corrective_round_used" -eq 0 ] && [ "$corrections_only" = "yes" ]; then
      corrective_round_used=1
      round_cap=$((round_cap + 1))
      diff_base=$(git -C "$worktree" rev-parse HEAD 2>/dev/null || printf '%s' "$base")
      correction_scope=$(review_correction_scope "$diff_base" "$reviewer_report")
    elif [ "$earned_round_used" -eq 0 ] && [ "$round" -ge 2 ] && [ "$round" -eq "$max_review_rounds" ] &&
      [ -z "$(report_field "$reviewer_report" LOOP-TIMEOUT)" ] &&
      [ -n "$(round_findings_not_in "$reviewer_report" "$round1_findings")" ]; then
      # The finding moved (issue #1090): round 2 named a `BLOCKING:` line round 1 did not, so one more round grades
      # a rework a worker can still act on. A round the bound ended names nothing and buys none.
      earned_round_used=1
      round_cap=$((round_cap + 1))
    else
        return 2
    fi
  fi
return 0
}
