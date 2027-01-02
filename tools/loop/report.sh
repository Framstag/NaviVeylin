#!/usr/bin/env bash
# report.sh — the run's report: what it was allowed to spend, what it spent it on, and what it left open.
#
# The report is the interface. Concept doc §6 asks a loop to justify itself with numbers, and the wrapper
# is the only component that can observe them without trusting a model, so every number below is read
# from the state file (or from git) rather than from a report a child wrote (D11).
#
# It answers the three questions a finished run has to answer on its own (#208): which items were handled
# and how each ended (the table, with the item's own reason when the outcome is not a closure), what each
# one cost (the table's `wall`, `tools`, `tokens`, `context` and `calls` columns — the middle three summed from the
# child's own event stream, the last a ratio of two of them, `-` where nothing was reported — and the run-level
# `spent`), and what the caller must now do — the named action list at the end, built from the state and from git,
# never from a count.
#
# Beside those three, and about the loop rather than about one run, it says whether the loop is getting better
# (#247): the review round-1 pass rate, the item wall median, minimum and maximum, and — since issue #757 — the
# run's tool calls per turn beside the items below the recorded floor, totalled from the same
# state, and the one figure that state does not hold — the landings that reddened `main` — named where it lives
# rather than fetched, because the report reads the state and git and never the tracker.
#
# Since issue #759 it also says where the spend went: the clock split by the phase that spent it (the model time,
# the project's gate, every other tool), the tokens split by the role that spent them (worker, reviewer, the round
# before the gate, tail), and the share of the tokens spent after an item's first gate. All three are read from the
# state, which records them when the item's stream is read — a run that paid two thirds of its clock inside the gate
# and one that paid it reading printed the same shapes before these lines existed.
#
# Since issue #811 it counts the closes that were waived: an item may close over a gate that did not pass, and the
# state records the clause and the suite beside the tally (`state.sh done --gate-waived`). The `waived:` line prints
# how many of the run's closed items that was and which suite each waiver named — the number that decides whether a
# failing suite is flaky or broken. Prose is not a rate: before the field existed a waived red and a green gate both
# printed `result: done`, and nothing accumulated the evidence that would either fix the flake or name it.
#
# Since issue #841 it says which of its own figures are lower bounds: a stream a child outgrew was rotated, the
# adapter records what that rotation dropped, and the state carries the record beside the spend it is missing from
# (`metrics.streamRotation`). The `truncated:` line names the items whose figures are short, with the figure each
# dropped — the run's totals print the same whether one item was cut or nine, so the extent alone is not the answer.
# A **warning, never a stop**, like every figure beside it.
#
# Since issue #1113 it prints the share of the run's items whose guideline route resolves, beside the archive's: the
# `LOOP-ROUTE:` line a report carries is resolved by the gate (`evidence-check.sh`, C6) and its counts only ever reached
# the round's log, so a run that routed every item and one that routed none printed the same shapes. The counted set is
# the items whose record names a change carrying a route line, so an item that could never resolve one is outside the
# denominator rather than read as a miss.
#
# `--state <file>` reports on a state `state.sh init` kept before it replaced it, so a finished run's
# counters, verdicts and stop reason survive the next run starting (issue #207). Without it the report is
# the run in place, exactly as before.
#
# A run's spend is its own. The difference between the clock and `run.startedEpoch` describes the run only
# while its window is open, so the spend is measured to the stop the run recorded once it closed; a state
# whose window closed without a stop cannot say what it spent, and the report names the run its numbers
# belong to instead of printing a budget left below zero.
#
# Exit: 0 ok, 2 usage.
#
# Usage: report.sh [--state <file>] [--json] [--from-events] [--actions]
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/loop/lib.sh
source "$here/lib.sh"

json=0
from_events=0
actions_only=0
state_opt=""
while [ $# -gt 0 ]; do
  case "$1" in
    --json) json=1; shift ;;
    --from-events) from_events=1; shift ;;
    --actions) actions_only=1; shift ;;
    --state) need_value "$@"; state_opt="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,/^set -uo pipefail/p' "$0"; exit 0 ;;
    *) loop_die "report: unknown argument $1" ;;
  esac
done

loop_resolve
loop_roles_load
# An archived run is named on the command line; a relative name is relative to the project, as every other
# path the loop takes from its environment is.
state_file="$LOOP_STATE_FILE"
if [ -n "$state_opt" ]; then
  case "$state_opt" in /*) state_file="$state_opt" ;; *) state_file="$LOOP_ROOT/$state_opt" ;; esac
fi
[ -f "$state_file" ] || loop_die "report: no run state at $state_file"

# ── the record's own reading (#907, the change `the-print-sites-are-converted`) ───────────────────────────────
# The state stays the authority for every figure this report derives — three shipped requirements name it — and
# `--from-events` adds the record's second reading beside them: the counts recomputed from the JSON lines the run
# wrote, one difference line per figure the two disagree about, and the first item the record lacks. Nothing here
# replaces a figure, and a difference does not refuse the report: it is evidence about the vocabulary, and a person
# asking a finished run what it did gets the answer whether the record is complete or not (D3). The record's path is
# the state's, without its `.json`, as `lib.sh` derives the writer's from `LOOP_STATE_FILE` — so an archived state
# reads the record that was archived beside it, and the rotation's kept file is read first when it is there.
record_file="${state_file%.json}-events.jsonl"
record_present=0
if [ -f "$record_file" ] || [ -f "$record_file.1" ]; then record_present=1; fi
record_counts='{}'
record_byissue='{}'
record_missing='[]'
if [ "$from_events" -eq 1 ] && [ "$record_present" -eq 1 ]; then
  # The outcome events are the record's spelling of what each item became, and one occurrence per item is what a
  # count is: an item may carry two outcome events (`item-closed` for an attempt the base already had, `item-result`
  # for the round that landed it), so the last event per issue decides and the vocabulary's `closed` maps to the
  # state's `done`.
  # One reading of the record gives both shapes a figure needs: `byIssue` is the last outcome per issue, which is what
  # "did the record see this item at all" asks, and `counts` is how many items landed on each outcome, which is what a
  # run-level figure asks. Deriving one from the other re-reads the stream twice and lets the two disagree.
  record_reading=$({ [ -f "$record_file.1" ] && cat "$record_file.1"; cat "$record_file"; } 2>/dev/null |
    jq -cs '[ .[]
      | select(.kind == "item-result" or .kind == "item-blocked" or .kind == "item-closed")
      | { issue: (.issue | tostring),
          outcome: (if .kind == "item-closed" then "done"
                    elif .kind == "item-blocked" then "blocked"
                    else .result end) } ]
      | (reduce .[] as $e ({}; .[$e.issue] = $e.outcome)) as $byIssue
      | { byIssue: $byIssue,
          counts: (reduce ($byIssue | to_entries[]) as $k ({}; .[$k.value] = ((.[$k.value] // 0) + 1))) }' 2>/dev/null) \
    || record_reading='{}'
  record_counts=$(printf '%s' "$record_reading" | jq -c '.counts // {}' 2>/dev/null) || record_counts='{}'
  record_byissue=$(printf '%s' "$record_reading" | jq -c '.byIssue // {}' 2>/dev/null) || record_byissue='{}'
  record_missing=$(jq -c --argjson seen "$record_byissue" \
    '[ .items[] | (.issue | tostring) ] | map(select($seen[.] == null))' "$state_file" 2>/dev/null) \
    || record_missing='[]'
fi

if [ "$json" -eq 1 ]; then
  if [ "$from_events" -eq 1 ]; then
    jq -c --argjson counts "$record_counts" --argjson missing "$record_missing" --argjson present "$record_present" \
      '{run, items, excluded, budgetLeft: (.run.items - (.items | length)),
        record: {present: ($present == 1), counts: $counts, missing: $missing}}' "$state_file"
  else
    jq -c '{run, items, excluded, budgetLeft: (.run.items - (.items | length))}' "$state_file"
  fi
  exit "$LOOP_OK"
fi

# `--actions` prints the numbered list alone (#973): the report is read once at a desk, and a caller who has already
# read it wants the list again after acting on part of it. The list is the report's last block and reads the same
# state and git as the rest, so the whole report is still built and only its output is silenced until the list is
# reached — which is what keeps the flag from becoming a second report.
if [ "$actions_only" -eq 1 ]; then exec 3>&1 1>/dev/null; fi

items=$(jq -r '.run.items' "$state_file")
minutes=$(jq -r '.run.minutes' "$state_file")
closed=$(jq -r '[.items[] | select(.result == "done")] | length' "$state_file")
# The closures this run adopted rather than worked (issue #1065): `state.sh done --adopted yes` records the fact on
# the item, and this figure splits it out of `closed` so that a run which spent nothing on half its closures does not
# print the same shape as one that spent on all of them. It is read from the field and never derived from the spend —
# an authored closure under a provider that streams no usage carries the same dash (report#zeroUsagePrintsDashNotZero).
adopted_closed=$(jq -r '[.items[] | select(.result == "done" and .adopted == true)] | length' "$state_file")
misdiagnosed=$(jq -r '[.items[] | select(.result == "falsified")] | length' "$state_file")
skipped=$(jq -r '[.items[] | select(.result == "skipped")] | length' "$state_file")
blocked=$(jq -r '[.items[] | select(.result == "blocked")] | length' "$state_file")
# The item a bound cut is counted apart from one that blocked (issue #785): it spent budget, so the budget left
# subtracts it, and it is no question — the next run resumes the phase the run's own clock ended.
cut=$(jq -r '[.items[] | select(.result == "cut")] | length' "$state_file")

printf '**agent-issue-loop — %s** (budget %s items / %s min · review %s · review rounds %s · may-close %s · max-decisions %s · base %s)\n\n' \
  "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$items" "$minutes" \
  "$(jq -r '.run.review' "$state_file")" "$(jq -r '.run.maxReviewRounds // "?"' "$state_file")" \
  "$(jq -r '.run.mayClose' "$state_file")" \
  "$(jq -r '.run.maxDecisions' "$state_file")" \
  "$(jq -r '.run.base | .[0:12]' "$state_file")"

# Where every figure below comes from (D3): the state is the run's authority, and the record the run wrote is the
# second reading `--from-events` asks it against. The line is printed whether the flag was given or not, so a reader
# of a report knows what the numbers are before learning that another reading of them exists.
printf 'source: the state file is the authority for every figure below · the record is a cross-check (--from-events)\n\n'

# The bounds every figure below was measured against (issue #815): the character bound an item's tool results were
# cut at, the two context bounds its `context` column is read against, and the byte bound on the composed worker
# prompt every turn of an item re-sends (issue #1082). They are printed beside the budget for the reason the budget
# is: a run at another bound is a different run, and a state whose record does not name it leaves a comparison of two
# runs' rates as a comparison of two numbers nobody wrote down. `?` is a state written before the record carried them
# — not `0`, which is a configuration that records no bound (the rule every unreported figure already follows).
printf 'bounds: result bound %s · context warn %s · context max %s · worker prompt %s\n\n' \
  "$(jq -r '.run.toolResultMaxChars // "?"' "$state_file")" \
  "$(jq -r '.run.itemContextWarn // "?"' "$state_file")" \
  "$(jq -r '.run.itemContextMax // "?"' "$state_file")" \
  "$(jq -r '.run.workerPromptMaxBytes // "?"' "$state_file")"

# The budget left subtracts one run's spend from the same run's budget, so the spend has to be that run's:
# from its start to the stop it recorded when it ended, and from its start to the clock only inside the
# window it was given. Past the deadline with no recorded stop, the clock no longer belongs to this run —
# measured 2026-10-20, a later 30-minute run had re-initialised the state file and the report printed
# `budget left -421 min` about a 480-minute run it knew nothing about (issue #207).
is_num() { case "${1:-}" in ''|*[!0-9]*) return 1 ;; *) return 0 ;; esac; }

# The record's second reading of the run-level counts (#907, the change `the-print-sites-are-converted`, D3/D4). The
# state is the authority — this prints beside it and never instead of it — and agreement adds no line at all: the
# claim is that a healthy run prints none, so a line saying "0 differences" would be a figure nobody reads. A
# difference names both numbers and the first item the record lacks, because a totals-only line sends a reader
# through the item table to find which one went missing.
record_crosscheck() { # → the difference lines, or the line that says the record is absent
  local rec_items fig r s lacks missing_n missing_first count=0
  [ "$from_events" -eq 1 ] || return 0
  if [ "$record_present" -eq 0 ]; then
    printf 'record: absent — %s holds no record, so no figure here is cross-checked and no agreement is claimed\n\n' \
      "$record_file"
    return 0
  fi
  rec_items=$({ [ -f "$record_file.1" ] && cat "$record_file.1"; cat "$record_file"; } 2>/dev/null |
    jq -s '[.[] | select(.kind == "run-start")] | (.[-1].items // "")' 2>/dev/null) || rec_items=""
  missing_n=$(printf '%s' "$record_missing" | jq -r 'length' 2>/dev/null) || missing_n=0
  is_num "$missing_n" || missing_n=0
  missing_first=$(printf '%s' "$record_missing" | jq -r '.[0] // ""' 2>/dev/null) || missing_first=""
  for fig in items closed blocked cut skipped; do
    case "$fig" in
      items) r="$rec_items"; s="$items" ;;
      closed) r=$(printf '%s' "$record_counts" | jq -r '.done // 0'); s="$closed" ;;
      blocked) r=$(printf '%s' "$record_counts" | jq -r '.blocked // 0'); s="$blocked" ;;
      cut) r=$(printf '%s' "$record_counts" | jq -r '.cut // 0'); s="$cut" ;;
      skipped) r=$(printf '%s' "$record_counts" | jq -r '.skipped // 0'); s="$skipped" ;;
    esac
    [ "$r" = "$s" ] && continue
    lacks=""
    if [ "$missing_n" -gt 0 ]; then
      lacks=" — the record lacks #$missing_first"
      [ "$missing_n" -eq 1 ] || lacks="$lacks (and $((missing_n - 1)) more)"
    fi
    printf 'record: %s %s · the state says %s%s\n' "$fig" "${r:--}" "$s" "$lacks"
    count=$((count + 1))
  done
  [ "$count" -eq 0 ] || printf '\n'
  return 0
}

# Why the run ended is one of its numbers now: `next` names the condition (item cap, deadline, empty queue,
# two consecutive refusals, the remaining-time floor) and the run records it, so the report and the state
# file cannot disagree about the end (#184). A run that has not stopped says so, because the report can be
# printed while it is still going.
stop_reason=$(jq -r '.run.stop.reason // ""' "$state_file")

# A run that wrote this state and is not running any more is not a run that is going: the state names the
# process that wrote it, and a run that recorded no stop while its process is gone is a run that was killed
# (measured 2026-10-22: the run killed at 19:19 left a state that read "the run is still going" with 217
# minutes of budget left). The clock since its start is not its spend any more, so no budget left is printed
# for it either.
owner_pid=$(jq -r '.run.ownerPid // 0' "$state_file" 2>/dev/null || printf 0)
case "$owner_pid" in ''|*[!0-9]*) owner_pid=0 ;; esac
owner_gone=0
if [ "$owner_pid" -gt 0 ] && [ -z "$stop_reason" ] && ! kill -0 "$owner_pid" 2>/dev/null; then
  owner_gone=1
fi

run_epoch=$(jq -r '.run.startedEpoch // ""' "$state_file")
deadline_epoch=$(jq -r '.run.deadlineEpoch // ""' "$state_file")
deadline_at=$(jq -r '.run.deadlineAt // "an unrecorded time"' "$state_file")
stop_at=$(jq -r '.run.stop.at // ""' "$state_file")
# What the run spent is what it **worked**, and since the quota hold those are two different numbers: a wait for
# a condition outside the run moves the deadline with it (`state.sh hold`), so the pause is neither in the budget
# nor in the spend. Read as the clock alone, a run of three items that waited six hours reported 540 minutes
# against a 480-minute budget — a negative number nobody could act on. So the clock is read minus every recorded
# hold, and the waits are named beside it: the summary then says how long the run waited, which the items' own wall
# times cannot (they start and end inside a child and never span a hold).
paused_secs=$(jq -r '[(.run.holds // [])[].seconds] | add // 0' "$state_file" 2>/dev/null)
is_num "$paused_secs" || paused_secs=0
paused_min=$(( paused_secs / 60 ))
paused_note=""
if [ "$paused_min" -gt 0 ]; then
  paused_note=" · paused ${paused_min} min in $(jq -r '(.run.holds // []) | length' "$state_file") wait(s)"
fi
spent_min=""
if is_num "$run_epoch" && is_num "$deadline_epoch"; then
  if [ -n "$stop_at" ] && stop_epoch=$(date -u -d "$stop_at" +%s 2>/dev/null); then
    spent_min=$(( (stop_epoch - run_epoch) / 60 - paused_min ))
  elif [ "$(date +%s)" -le "$deadline_epoch" ]; then
    spent_min=$(( ( $(date +%s) - run_epoch ) / 60 - paused_min ))
  fi
  # A wait is recorded when it is **taken** — before the run sleeps in it — so a report read while the run is
  # still asleep can see more waiting than elapsed clock. Work spent is not a negative number, and the budget the
  # summary derives stays the budget: the figure floors at zero, with the wait named beside it either way.
  [ -z "$spent_min" ] || [ "$spent_min" -ge 0 ] || spent_min=0
fi
# The window the run recorded, in seconds (issue #883): the start `state.sh init` wrote and the stop it wrote when it
# ended. Both are in the state, so the figure is their difference and never a second reading of the clock — a run that
# has not stopped has no window to print, and says so rather than dating itself from the moment the report ran.
window_secs=""
if is_num "$run_epoch" && is_num "${stop_epoch:-}"; then
  window_secs=$(( stop_epoch - run_epoch ))
  [ "$window_secs" -gt 0 ] || window_secs=""
fi
# The price of a landing (issue #1077). Until this figure the yield line counted how a run's items ended and nothing
# about what they cost, so `closed 1` read the same for a run that spent 1 Mtok and one that spent 40, and the
# division was the reader's — the guideline section that owns the line had to do it by hand for the archived run of
# 2026-11-20 (`44.8 Mtok a closure over the four`). It is the ratio the item states, over the run's **own** items: the
# tokens the item table's `tokens` column and the `by epic:` line already sum — input, output and the cache reads and
# writes — over the closures the line prints, adopted ones included, because the line's other counts are that same
# set. A run that landed nothing prices no landing, and a run whose items reported no tokens has nothing to divide:
# both print the dash this report already prints for an unmeasured spend, never the zero a sum of nothing would read
# as. It is a ratio over the run's own items and no quality measure of what they shipped.
per_landing=$(jq -r --argjson closed "$closed" '
  def mtok: ((. / 1000000 * 10 | round) / 10 | "\(.) Mtok");
  [ .items[]
    | (.metrics.tokens // null)
    | if . == null then null else ((.input // 0) + (.output // 0) + (.cacheRead // 0) + (.cacheWrite // 0)) end
    | select(. != null) ] as $t
  | if $closed == 0 or ($t | length) == 0 then "-"
    else (($t | add) / $closed | mtok) end' "$state_file")
if [ "$owner_gone" -eq 1 ]; then
  printf 'closed %s · mis-diagnosed %s · skipped %s · blocked %s · cut %s · of which adopted %s · tokens per landed item %s · budget left unknown: the run that wrote this state is gone (pid %s) — it was killed and recorded no stop\n\n' \
    "$closed" "$misdiagnosed" "$skipped" "$blocked" "$cut" "$adopted_closed" "$per_landing" "$owner_pid"
elif [ -n "$spent_min" ]; then
  printf 'closed %s · mis-diagnosed %s · skipped %s · blocked %s · cut %s · of which adopted %s · tokens per landed item %s · budget left %s items / %s min · spent %s min%s\n\n' \
    "$closed" "$misdiagnosed" "$skipped" "$blocked" "$cut" "$adopted_closed" "$per_landing" \
    "$((items - closed - misdiagnosed - skipped - blocked - cut))" "$((minutes - spent_min))" "$spent_min" "$paused_note"
else
  printf 'closed %s · mis-diagnosed %s · skipped %s · blocked %s · cut %s · of which adopted %s · tokens per landed item %s · budget left unknown: these numbers belong to another run — its window closed at %s and it recorded no stop\n\n' \
    "$closed" "$misdiagnosed" "$skipped" "$blocked" "$cut" "$adopted_closed" "$per_landing" "$deadline_at"
fi
# …and the record's own reading of the same figures, where `--from-events` asked for it (D3).
record_crosscheck

printf 'stop: %s\n\n' "$(if [ -n "$stop_reason" ]; then printf '%s' "$stop_reason";
  elif [ "$owner_gone" -eq 1 ]; then printf 'the run that wrote this state is gone — its process (pid %s) is not running and it recorded no reason' "$owner_pid";
  else printf 'not stopped — the run is still going, or it ended without recording a reason'; fi)"

# What each item spent, read against a recorded band (issue #662). The spend was printed beside nothing: the row
# carried the item's tokens, the table a column, and the run a total, so a run that cost twice what the one before
# it cost printed the same shapes as a healthy one. The bound is a recorded value (`LOOP_ITEM_TOKENS_WARN`,
# beside the two clocks in loop.conf) and this line names the items above it, because the column's ratio is read
# against it. It is a **warning, never a stop**: nothing below changes an item's outcome, so the line says what
# was measured and the caller decides. A configuration that records `0` — or no key at all, which is what a ported
# project's loop.conf is — flags nothing, and the line says the flag is off rather than `none`, which would read as
# a measurement nobody made (the rule the spend columns already follow for an unreported figure).
item_tokens_warn=$(loop_conf_value LOOP_ITEM_TOKENS_WARN)
case "$item_tokens_warn" in ''|*[!0-9]*) item_tokens_warn=0 ;; esac
if [ "$item_tokens_warn" -gt 0 ]; then
  printf 'over the item token bound (%s tokens): %s\n' "$item_tokens_warn" "$(jq -r --argjson b "$item_tokens_warn" '
    [ .items[]
      | ((.metrics.tokens // null) as $t
         | if $t == null then null
           else (($t.input // 0) + ($t.output // 0) + ($t.cacheRead // 0) + ($t.cacheWrite // 0)) end) as $tot
      | select($tot != null and $tot > $b)
      | "#\(.issue) \(((($tot / $b) * 10) | round) / 10)x" ]
    | if length == 0 then "none" else join(" · ") end' "$state_file")"
else
  printf 'over the item token bound: off — LOOP_ITEM_TOKENS_WARN records %s, so no item is flagged\n' "$item_tokens_warn"
fi

# The bound's rate is a figure of the run, not a property of one item (issue #809): the run of 2026-11-06 21:19Z
# ended 2 of its 11 items at `LOOP_ITEM_CONTEXT_MAX` — 18 % of what it attempted, 36 Mtok spent with nothing landed —
# and every line that described them read `cut`, while no line said how often it happens. A run that hits the bound
# five times as often as the archive therefore printed the same shapes as a healthy one. So the rate is printed
# beside the token band, the archive's beside it, and the items the bound ended are named with what each kept — the
# turns it spent and the files its leftover patch carries, which is the price of the phase the next run resumes
# (`state.sh done --leftover`).
#
# The class is the record's own mechanism (`stopReason: bound`), the word every arm that ends a child at a bound the
# run enforces already writes, so the line asks for no new vocabulary and a state written before it existed answers.
# Each side is counted over the records that *can* name a mechanism: on 2026-11-09, 160 of the archive's 407 item
# records predate the field (`state#aBlockAtTheRunsBoundIsNoRefusal`), and an item that could never be counted a hit
# inflates the denominator, so the rate reads lower than it is — the one direction this line exists to stop.
bound_share() { # bound_share <hits> <items> → "18.2 %", or "-" when there is nothing to divide by
  local hits="$1" all="$2" tenths
  case "$hits" in ''|*[!0-9]*) printf '-'; return 0 ;; esac
  case "$all" in ''|*[!0-9]*|0) printf '-'; return 0 ;; esac
  tenths=$(( (hits * 1000 + all / 2) / all ))
  printf '%s.%s %%' $(( tenths / 10 )) $(( tenths % 10 ))
}

cap_items=$(jq -r '.items | length' "$state_file")
# What the line counts is the question the requirement asks — how many of the items the run's own bound ended — and
# the record answers it in **two** fields, not one (measured 2026-11-10). The fifth result `cut` exists for exactly one
# reason: a bound the run enforces ended a phase of the item (`state.sh`, `run.sh`: a turn bound, a context bound, the
# child clock, the run's deadline or a vanished writer), so every item carrying it is a hit. `stopReason: bound` is the
# narrower field and the one a reader checks: #898 and #883 were ended by a bound the run enforced — a review round's
# turn bound and the item's context bound inside the reviewer phase — and a tree that wrote them before the run's item #898 exposed the cut
# recorded those cuts with no class, so a run whose cuts were all review rounds printed `0 of N` while its items were
# being thrown away (2026-11-10: three such cuts in two of the day's three runs, none named). The class is written for
# a round too since the run's item #898 exposed the cut, so a new record answers in both fields and the result still answers for the old ones.
# A record written before `cut` existed carries the same fact as `blocked` + `bound`, so that pair is counted too;
# counting `cut` alone would lower the archive's rate for the one direction it exists to expose.
#
# The two halves are named apart so the hit is visibly a disjunction and so the mutation set can drop one of them
# without a jq program quoted inside a sed expression.
bound_hit_result='(.result == "cut")'
bound_hit_mechanism='((.stopReason // "") == "bound")'
bound_hit_select="select($bound_hit_result or $bound_hit_mechanism)"
cap_hits=$(jq -r "[.items[] | $bound_hit_select] | length" "$state_file")
cap_named=$(jq -r "[ .items[]
                     | select($bound_hit_select)
                     | \"#\(.issue)\"
                       + (if (.metrics.turns // null) == null then \"\" else \" \(.metrics.turns) turns\" end)
                       + (if (.leftoverFiles // null) == null then \"\" else \", \(.leftoverFiles) files\" end) ]
                   | join(\" · \")" "$state_file")

# The archive is the finished runs `state.sh init` kept beside this one — the directory it derives, a project's
# `LOOP_RUNS_DIR` when it records one — read in one pass over every file it holds, with the run being reported left
# out so the line does not count it twice.
archive_runs=$(loop_conf_value LOOP_RUNS_DIR)
case "$archive_runs" in
  "") archive_runs="$(dirname "$state_file")/runs" ;;
  /*) ;;
  *) archive_runs="$LOOP_ROOT/$archive_runs" ;;
esac
archive_hits="" archive_items=""
archive_files=()
if [ -d "$archive_runs" ]; then
  for f in "$archive_runs"/*.json; do
    [ -f "$f" ] || continue
    [ "$f" = "$state_file" ] && continue
    archive_files[${#archive_files[@]}]="$f"
  done
  if [ ${#archive_files[@]} -gt 0 ]; then
    # The archive is read with the run's own selector, over every record rather than over the ones that name a
    # mechanism: the field is the narrower half of the same fact, so an archive counted by it alone would print a rate
    # the run's own side cannot be compared with (`report#theBoundRateIsNamed`).
    archive_hits=$(jq -rs "[ .[] | .items[]? | $bound_hit_select ] | length" "${archive_files[@]}" 2>/dev/null)
    archive_items=$(jq -rs '[ .[] | .items[]? ] | length' "${archive_files[@]}" 2>/dev/null)
  fi
fi
case "$archive_hits" in ''|*[!0-9]*) archive_hits="" ;; esac
case "$archive_items" in ''|*[!0-9]*) archive_hits="" ;; esac
archive_clause="-"
if [ -n "$archive_hits" ]; then
  archive_clause="$archive_hits of $archive_items items a bound ended ($(bound_share "$archive_hits" "$archive_items"))"
fi
printf 'bound: %s of %s items (%s) · archive: %s' \
  "$cap_hits" "$cap_items" "$(bound_share "$cap_hits" "$cap_items")" "$archive_clause"
[ -z "$cap_named" ] || printf ' · %s' "$cap_named"
printf '\n'

# The share of the run's items whose guideline route resolves (issue #1113). The resolution landed as the gate's C6
# (`evidence-check.sh`, #1080) and the line it reads landed in the report block (`prompts/worker.md`, #1081), and
# neither printed a figure: C6's counts went into the round's own log, which no record reads back, so a run that
# routed every item and a run that routed none printed the same report — and #974's "Measure after", the share of
# the items that wrote a report, had no number to move from its 55 % baseline.
#
# The counted set is the items whose record names a change carrying at least one route line. An item naming no change,
# and a change carrying no route line, are outside the denominator rather than counted as a miss: an item that could
# never be counted a hit inflates the denominator, so a figure that falls as the tree heals is the one direction this
# line exists to stop — the rule `bound_share`'s own denominator already follows. The change is the field the record
# already keeps (`done --change`), resolved live first and in the archive second, because a landed item's change is an
# archive entry by the time its run is reported; no record field is added, so a state written before this line landed
# answers.
#
# The resolution is `lib.sh`'s (`loop_route_lines`, `loop_route_ids`, `loop_route_resolves`), the one the gate applies,
# so the two readers cannot disagree — which is what lets one mutation redden both.
route_guide_dir=$(loop_conf_value LOOP_GUIDELINE_DIR)
route_family=$(loop_change_family)
route_prefix=$(loop_conf_value LOOP_CHANGE_ARCHIVE_PREFIX)

# The directories a change name may sit in, read once: the change family's own directories and the archive's, keyed by
# the name the change carries **after** its archive's prefix is stripped. `loop_change_path` is the one derivation that
# strips it, so a name is canonically spelled in one place and no reader here repeats the project's pattern. Two
# spellings map onto that key: the canonical name, and the archived directory's own name, because a record keeps the
# spelling the change had when the item was started and an item that landed under an archived change keeps
# `<date>-<name>`. Built once because the alternative is a pass over every archived directory per item, and the
# archive of this project holds 788.
declare -A route_dir_by_name=() route_dir_alias=() route_lines_by_dir=()
route_dir_index() {
  local dir rel name
  # the archive first, the live family second, so a change worked again under a name it was archived under is read
  # from the directory that carries the work
  for dir in "$LOOP_ROOT/$route_family"/archive/*/ "$LOOP_ROOT/$route_family"/*/; do
    [ -d "$dir" ] || continue
    rel=${dir#"$LOOP_ROOT"/}; rel=${rel%/}
    [ "$rel" = "$route_family/archive" ] && continue
    # the trailing element is what makes an archived path one the derivation reads as a path *inside* a change
    name=$(loop_change_path "$rel/x.md" "$route_family" "$route_prefix")
    name=${name#"$route_family"/}; name=${name%/*}
    route_dir_by_name["$name"]="$rel"
    route_dir_alias["${rel##*/}"]="$name"
  done
}

route_counts_of() { # <state file>… → "<items whose every route line resolves> <items whose change carries a route line>"
  local f change dir lines line doc id ok hits=0 total=0 _issue
  for f in "$@"; do
    [ -f "$f" ] || continue
    while IFS=$'\t' read -r _issue change; do
      [ -n "$change" ] || continue
      change=${route_dir_alias["$change"]:-$change}
      dir=${route_dir_by_name["$change"]:-}
      [ -n "$dir" ] || continue
      if [ -z "${route_lines_by_dir["$dir"]+cached}" ]; then
        route_lines_by_dir["$dir"]=$(loop_route_lines "$LOOP_ROOT/$dir")
      fi
      lines=${route_lines_by_dir["$dir"]}
      [ -n "$lines" ] || continue
      total=$((total+1)); ok=1
      while IFS= read -r line; do
        doc=$(sed -n 's/^.*LOOP-ROUTE:[[:space:]]*\([^[:space:]]*\).*$/\1/p' <<<"$line")
        id=$(sed -n 's/^.*§\([0-9][0-9a-z]*\).*$/\1/p' <<<"$line")
        case "$doc" in
          "$route_guide_dir"/*) ;;
          *) ok=0; continue ;;
        esac
        loop_route_resolves "$LOOP_ROOT" "$doc" "$id" || ok=0
      done <<<"$lines"
      [ "$ok" -eq 1 ] && hits=$((hits+1))
    done < <(jq -r '.items[]? | [.issue, (.change // "")] | @tsv' "$f" 2>/dev/null)
  done
  printf '%s %s\n' "$hits" "$total"
}

archive_route="-"
if [ -z "$route_guide_dir" ] || [ ! -d "$LOOP_ROOT/$route_guide_dir" ]; then
  # A project that names no guideline directory owes no route, and printing `0.0 %` would read as a measurement
  # nobody made: the line says why it counts nothing, as C6's own note does.
  printf 'route: - · no guideline directory at %s — a route cannot resolve, so none is counted\n' \
    "${route_guide_dir:-<unnamed>}"
else
  route_dir_index
  read -r route_hits route_items <<<"$(route_counts_of "$state_file")"
  if [ ${#archive_files[@]} -gt 0 ]; then
    read -r archive_route_hits archive_route_items <<<"$(route_counts_of "${archive_files[@]}")"
    if [ "${archive_route_items:-0}" -gt 0 ]; then
      archive_route="$archive_route_hits of $archive_route_items ($(bound_share "$archive_route_hits" "$archive_route_items"))"
    fi
  fi
  printf 'route: %s of %s item(s) whose report routes (%s) · archive: %s\n' \
    "$route_hits" "$route_items" "$(bound_share "$route_hits" "$route_items")" "$archive_route"
fi

# The two routes a round carried, compared (issue #977). Until this line the worker's own `LOOP-ROUTE:` line and the
# reading set the reviewer derived with `check-rule-routes.sh --diff` were never put beside each other, so a change
# written against one guideline section and graded against another passed with the misroute invisible — and the one
# figure that would say whether the guidelines make a change correct rather than only well described did not exist. The
# line prints only where a round's two sets differed: a run whose routes agree, and a state written before the figure
# existed, both say nothing, because a `0 of 0` would read as a comparison nobody made.
route_divergence_line=$(jq -r '
  ([.items[] | select((.metrics.reviewRounds // 0) > 0)] | length) as $reviewed
  | ([.items[] | select((.metrics.routeDivergence // null) != null)]) as $dv
  | if ($dv | length) == 0 then ""
    else "route divergence: \($dv | length) of \($reviewed) reviewed item(s) · "
         + ([$dv[] | "#\(.issue) \(.metrics.routeDivergence)"] | join(" · "))
    end' "$state_file" 2>/dev/null || true)
[ -n "$route_divergence_line" ] && printf '%s\n' "$route_divergence_line"

# What class ended each archived record is derived on read, and never taken from the absence of a field (issue #922).
# The archive predates `done --stop-reason` — that vocabulary arrived with #865 — so 119 of its 140 blocked records
# and 15 of its 39 cut ones name no mechanism at all, and the analysis pass's `unclassified 119` was the blocked
# half of that absence counted as a class: a dash read as a zero. `lib.sh`'s `stop_class` decides the records whose own note quotes the `LOOP-TIMEOUT` sentence that
# ended them (21 of those 119, measured 2026-11-15 over the 158 archived states), and what it cannot decide is printed
# as its own figure instead of being summed into either side: counting it as a class would invent one, and counting it
# as decided would call a measurement nobody made an answer. The population is the records a class can belong to —
# `blocked` and `cut` — because a closed, skipped or falsified item is recorded with no class by design, and a
# denominator of all 511 records would drown the figure the line exists to print.
archive_classes="-"
if [ ${#archive_files[@]} -gt 0 ]; then
  archive_classes=$(jq -rs "$(bound_class_jq)"'
    [ .[] | .items[]? | select(.result == "blocked" or .result == "cut") ] as $ended
    | [ $ended[] | {cls: (stop_class),
                    round: (((.metrics.roundBound // null) != null) or ((bound_round) != null))} ] as $rows
    | [ $rows[] | select(.cls != "") ] as $decided
    | [ $rows[] | select(.cls == "" and .round) ] as $rounds
    | [ $rows[] | select(.cls == "" and (.round | not)) ] as $undecided
    | if ($ended | length) == 0 then "none — no archived record ended blocked or cut"
      else (if ($decided | length) == 0 then "none decided"
            else ($decided | map(.cls) | group_by(.) | map("\(.[0]) \(length)") | join(" · ")) end)
           + " — of \($ended | length) blocked or cut record(s): \($decided | length) decided,"
           + " \($undecided | length) undecidable, \($rounds | length) ended by a review round, not by the item"
      end' "${archive_files[@]}" 2>/dev/null)
fi
case "$archive_classes" in '') archive_classes="-" ;; esac
printf 'archive classes: %s\n' "$archive_classes"

# The rounds a bound ended are the other half of the same figure (issue #923): the class the line above counts is the
# **item's**, and the spec keeps it off a review round the run ended (issues #785, #790) — #898 was ended by the
# reviewer's turn bound at 110 turns and #883 by the item's context bound inside the reviewer phase, and both printed
# `cut` with nothing beside it. Since the run's item #898 the item carries `bound` and the key like any child the run ended, and
# the round is recorded as its own field (`metrics.roundBound`, written by `run.sh` and `state.sh done`), counted here
# beside the item's class and never folded into it: the two figures answer two questions — how many items the run threw
# away, and how many rounds it paid for and could not read. A record written before the field is read from its note by
# the same reader `state.sh` uses, and one whose note names the reviewer's key while its verdict is a round's
# (`cut-short`, `deadline`) is that round's, not the item's.
round_hits=$(jq -r "$(bound_class_jq)"'
  [ .items[] | select((.metrics.roundBound // null) != null or (bound_round) != null) ] | length' "$state_file")
round_named=$(jq -r "$(bound_class_jq)"'
  [ .items[] as $it
    | (if ($it.metrics.roundBound // null) != null
        then "\($it.metrics.roundBound.round // "-") \($it.metrics.roundBound.key)=\($it.metrics.roundBound.value)"
        else (($it | bound_round) as $b | if $b == null then "" else "- \($b.boundKey)=\($b.boundValue)" end)
        end) as $end
    | select($end != "")
    | "#\($it.issue) \($end)" ] | join(" · ")' "$state_file")
printf 'rounds a bound ended: %s of %s item(s) · %s\n' \
  "${round_hits:-0}" "$cap_items" "${round_named:-none}"

# The run's own table is the same reader as `state.sh report`, pointed at the same file.
LOOP_STATE_FILE="$state_file" bash "$LOOP_DIR/state.sh" report

printf '\nskipped: %s\n' "$(jq -r '[.items[] | select(.result == "skipped") | "#\(.issue) \(.verdict)\(if .note == "" then "" else " (\(.note))" end)"] | if length == 0 then "none" else join(" · ") end' "$state_file")"
# A falsified item is closed, but not by a change: the run measured that the item's premise does not hold. It is
# named apart from the closures so a run that only falsified does not read as a run that delivered (openspec
# change `falsified-items-close-in-the-loop`).
printf 'mis-diagnosed: %s\n' "$(jq -r '[.items[] | select(.result == "falsified") | "#\(.issue) \(.metrics.rootCause // "")"] | if length == 0 then "none" else join(" · ") end' "$state_file")"
printf 'excluded before any work: %s\n' "$(jq -r '[.excluded[] | "#\(.issue) \(.verdict)\(if (.mechanism // "") == "" then "" else " (\(.mechanism))" end)"] | if length == 0 then "none" else join(" · ") end' "$state_file")"
# A request the close arm recorded open is answered again at each boundary and at the run's end (issue #1507): what
# is still waiting after its configured passes is named here rather than asked for ever.
request_open_max=$(loop_conf_value LOOP_REQUEST_OPEN_MAX_PASSES)
case "$request_open_max" in ''|*[!0-9]*) request_open_max=3 ;; esac
printf 'requests waiting: %s\n' "$(jq -r --argjson max "$request_open_max" '[.items[] | select((.landed.state // "") == "request-open") | "#\(.issue) request #\(.landed.request) (passes \(.landed.passes // 0) of \($max)\(if (.landed.passes // 0) >= $max then ", not asked again" else "" end))"] | if length == 0 then "none" else join(" · ") end' "$state_file")"
# The items a bound cut are named apart from the blocks, in the reader's own language: a phase the run ended at
# its own bound asked nobody a question, so the line says which phase was cut and what the next run resumes
# (issues #785, #790). The row reads the item's own `result` and nothing else — the mechanism vocabulary is what
# a state carries for a reader who asks *which* bound it was, not a second predicate the report needs to tell work
# from a refusal. A state a tree wrote before `cut` carried a bound keeps its two `blocked` items in the block
# tally, exactly as that tree counted them. Empty for a run with none, exactly as the other named lists are.
printf 'cut short by the run%ss own bound: %s\n' "'" "$(jq -r '[.items[] | select(.result == "cut") | "#\(.issue) \(.metrics.reviewVerdict // "-")\(if .note == "" then "" else " (\(.note))" end)"] | if length == 0 then "none" else join(" · ") end' "$state_file")"
# What the round%ss input bound cut, item by item (issue #924): the figures `run.sh` measured over the three parts
# it hands a round, recorded at `state.sh done --review-input` and printed here because a cut is the one thing about
# a round a reader cannot see in its report — the head a round was handed reads like the whole part. A run whose
# rounds were all under the cap records nothing, and the line says `none` as the ones beside it do.
printf 'what the bound cut from a round%ss input: %s\n' "'" "$(jq -r '[.items[] | select((.metrics.reviewInput // "") != "") | "#\(.issue) \(.metrics.reviewInput)"] | if length == 0 then "none" else join(" · ") end' "$state_file")"
# The rounds a bound cut and the run restarted in a fresh session (issue #918): a round that answered after a restart
# and one that answered first time read the same in every line above — the verdict, the round count and the spend are
# the round%ss own either way — so the restart is named here, with the bound that ended the round it replaced and the
# file it had written. `none` is a run whose rounds no bound cut.
printf 'rounds a bound cut and the run restarted: %s\n' "$(jq -r '[.items[] | select((.metrics.reviewRestart // "") != "") | "#\(.issue) \(.metrics.reviewRestart)"] | if length == 0 then "none" else join(" · ") end' "$state_file")"
# Which epic a group of the run's items belongs to is the fact the record did not hold (issue #920): the item named
# its class, its change and its spend, and the epic itself is never worked — a container is refused by the screen — so
# a run that worked six children of one epic printed six rows and nothing said they were one epic's work, and the
# 4.97 M tokens and 529.364 s of wall they cost was reachable only by summing `.items[]` by hand. The line groups the run's own
# items by the parent the screen recorded (`state.sh done` writes it out of the queue it read), and gives the three
# figures a person asks an epic for: how many of its children closed, what they spent and what they cost in clock.
# `n` is the run's children of that epic and not the epic's own count, because the report reads the state and git and
# never the tracker — the line says so by naming the children it counted, and a figure no child reported prints `-`
# rather than the zero a sum of nothing would read as.
printf 'by epic: %s\n' "$(jq -r '
  def dur: if . >= 3600 then ((. / 3600 * 10 | round) / 10 | "\(.) h")
           elif . >= 60 then "\((. / 60) | floor) m \(. % 60 | floor) s"
           else "\(. | round) s" end;
  def mtok: ((. / 1000000 * 10 | round) / 10 | "\(.) Mtok");
  def spent: (.metrics.tokens // null)
    | if . == null then null
      else ((.input // 0) + (.output // 0) + (.cacheRead // 0) + (.cacheWrite // 0)) end;
  ([.items[] | select((.parent // null) == null)]) as $alone
  | [.items[] | select((.parent // null) != null)] as $kids
  | if ($kids | length) == 0 then
      "none — no item of this run recorded an epic"
    else
      ($kids | group_by(.parent)
        | map(.[0].parent as $p
              | ([.[] | select(.result == "done")] | length) as $closed
              | ([.[] | spent | select(. != null)]) as $spend
              | ([.[] | select(.metrics.wallSeconds != null) | .metrics.wallSeconds]) as $walls
              | "epic #\($p): \($closed) of \(length) \(if length == 1 then "child" else "children" end) closed"
                + " · \(if ($spend | length) == 0 then "- tokens (no child reported them)" else ($spend | add | mtok) end)"
                + " · \(if ($walls | length) == 0 then "- wall (no child recorded one)" else ($walls | add | dur) end)")
        | join(" · ")) as $groups
      | "\($groups)\(if ($alone | length) > 0 then " · \($alone | length) item(s) in no epic" else "" end)"
    end' "$state_file")"
# The decisions the owner owes are read from what the run *wrote*, never from the verdict a worker chose:
# an item carries the label its own escalation recorded (`state.sh done --decision-label`), and an item the
# pre-screen excluded is escalated by that verdict's value — the one predicate run.sh repeats. Reading the
# verdict instead said `none` while `agent/needs-decision` had just been written (issue #177). An exclusion that
# carries the adoption's own mechanism is the run's own result, not the owner's question (issue #794): the
# mechanism is what `run.sh` writes when the branch is admissible and the merge's inputs refused it.
printf 'decisions the owner owes: %s\n' "$(jq -r --arg d "$(loop_role decisionAgent)" '
  [.items[] | select((.escalatedLabel // "") != "") | "#\(.issue)"]
  + [.excluded[] | select(.verdict == $d and (.mechanism // "") != "unmergeable") | "#\(.issue)"]
  | if length == 0 then "none" else join(" · ") end' "$state_file")"

# A hold is not a decision (#193), and it is not silence either (#1067). A round the run's own context ceiling ends
# writes `status/on-hold` with the shaping label — the ask that the item be split — and the item is then neither work
# nor a question: the decisions line above counts only the items that carry the decision label, so the round of
# 2026-11-24 held #1064 and #1021 for reshaping and its owner-facing line read
# `decisions the owner owes: #908 · #905 · #903`. The request stood in a label nothing a person reads names, so the
# holds get a line of their own, shaped like the decisions and printed beside them — a *request* and not an
# escalation: no label is written, no verdict changes and no count moves.
#
# Its two sources are the two places a hold stands: the run's own items — a skip whose verdict is one of the profile's
# `shapingVerdicts`, carrying no decision label — and the exclusions a pre-screen recorded as the profile's held
# verdict whose evidence names the profile's shaping agent, which is the same item met by the run after it. An item a
# person parked by hand leaves the same hold status and names no shaping label, so it stays off this line. The title
# names no profile value — the word for a hold is one of them, and a format string is where `tools/check-portability.sh`
# reads a leak — which is why it says "reshape requests" (owner decision C, #1067).
printf 'reshape requests: %s\n' "$(jq -r --arg h "$(loop_role heldVerdict)" --arg s "$(loop_role shapingAgent)" \
  --argjson sv "$(loop_role shapingVerdicts | jq -R -s 'split("\n") | map(select(length > 0))')" '
  [.items[] | select(.result == "skipped" and (.escalatedLabel // "") == "")
     | select((.verdict // "") as $v | ($sv | index($v)) != null) | "#\(.issue)"]
  + [(.excluded // [])[] | select(.verdict == $h and ((.evidence // "") | contains($s))) | "#\(.issue)"]
  | unique
  | if length == 0 then "none" else join(" · ") end' "$state_file")"

# The branches are read from git, not from a child's report: the run's own script created them. What each
# of them carries is asked once, by patch identity — the loop lands work as `fix: … (#N)`, so a branch whose
# work is already on the base is not an ancestor of it, and ancestry named leftovers as landings for ever
# (issue #228). The two answers are different: a branch that carries work is an action the caller owes, a
# branch that carries nothing is a leftover the caller may remove — and a flat list of names says neither.
base=$(jq -r '.run.base // ""' "$state_file")
branches=$(git -C "$LOOP_ROOT" branch --list 'loop-*' 'fix/issue-*' --format='%(refname:short)')
branch_table=""
while IFS= read -r branch; do
  [ -n "$branch" ] || continue
  if unlanded=$(loop_unlanded_commits "$LOOP_ROOT" "$base" "$branch"); then
    ahead=$(printf '%s\n' "$unlanded" | grep -c . || true)
  else
    ahead=1
  fi
  case "$ahead" in ''|*[!0-9]*) ahead=1 ;; esac
  branch_table="$branch_table$branch"$'\t'"$ahead"$'\n'
done <<< "$branches"
printf 'branches: %s\n' "$(if [ -n "$branches" ]; then printf '%s' "$branches" | paste -sd' ' -; else printf 'none'; fi)"
landed=$(printf '%s' "$branch_table" | awk -F'\t' '$2 == 0 { printf "%s%s", (n++ ? " " : ""), $1 }')
printf 'landed, removable: %s\n' "$(if [ -n "$landed" ]; then printf '%s' "$landed"; else printf 'none'; fi)"

# A publish the remote refused is a leftover, and a leftover is named here (issue #1027). The branch is one the run
# tried to publish and the remote does not carry, and the local head beside it is the sha a closure names and no
# reader can fetch — the sentence the difference between the two would otherwise have to be invented from. The list
# is the state's, so the report gains no input and no argument: an item's refusal is hung on the item beside
# `merged`, the base's on the run.
printf 'publish refused: %s\n' "$(jq -r '
  [ ((.run.publishRefused // [])[]),
    (((.items // [])[] | .publishRefused) // [])[] ]
  | map("\(.branch) (local \(.sha // "unresolved"), remote \(.remote // "nothing"))")
  | if length == 0 then "none" else "\(length) — \(join(" · "))" end' "$state_file")"
if [ -d "$LOOP_WORKTREE" ]; then
  printf 'worktree: %s (kept for the next run)\n' "$LOOP_WORKTREE"
else
  printf 'worktree: not present at run end (%s)\n' "$LOOP_WORKTREE"
fi
printf 'state: %s\n' "$state_file"

# ── whether the loop is getting better ───────────────────────────────────────────────────────────
# The report answers three questions about *one run* (#208) and none of them about the loop: a run that cost what
# the last one cost prints the same shapes as a run that is improving, so a person judged the loop's speed by hand
# from `run.json` and `items/*/reviewer-report-1.md` (issue #247). Two of the three figures are already in the
# state this report reads — `metrics.wallSeconds` and `metrics.reviewRounds`, recorded at `state.sh:494` and
# printed only per item — and this line is the run-level answer to them.
#
# The third, the landings that reddened `main`, is a number the state now holds (issue #709 — the change §D4 of
# `run-report-trend-figures` deferred it to): a landing records the commit its merge made, and `state.sh
# score-landings` reads the push run that commit caused once per landing and stores `landedReddenedMain`. This report
# still reads nothing but the state file and git: the network read happens at the landing rather than in every
# report, and a landing nobody has read yet prints as unscored rather than as a landing that did not break the base.
#
# A rate is not settled by one run, and the lines say the run they describe. A figure nobody measured prints `-`
# with its reason, never a zero — the rule the spend columns already keep.
#
# The pass rate is counted from the **verdict** a round ended on, never from `reviewRounds` alone (issue #247,
# review round 1): `reviewRounds` is the round the loop *attempted* — `run.sh:1680` sets it before the reviewer
# runs — so an item whose round 1 refused and then blocked records `1` exactly as one whose round 1 passed. The
# state records the verdict beside the count (`done --review-verdict`), and the three buckets below are the three
# things a reader has to tell apart: a round 1 that passed, a round that ended without a verdict (the reviewer's
# answer was cut, the run's clock ended it, it wrote, or the state predates the field), and an item no round ran
# for. A round that ended without a verdict is neither a refusal nor a pass, so it is named apart and is in no
# rate; a refused round 1 is a refusal even when it is also the last round the item got.
#
# The third figure the trend prints is the shape the spend was made in (issue #757): an item tool calls per
# turn. Every cost in this loop is turns times context, so a session that spent its budget in a chain of
# single-call turns is the defect no other line of the report can show — the archive reads 36 825 calls in
# 33 183 turns (1.11 per turn) at 78 k tokens a turn and 97 % cache read, and halving the calls per turn is worth
# about a third of it. The rate is derived from the two counts the state records (`metrics.calls`,
# `metrics.turns`), and an item below the floor `LOOP_ITEM_CALLS_PER_TURN_MIN` records is named beside the run
# own rate, the way the token line names an item above its band. It is a **warning, never a stop**: nothing in the
# run reads the key, and `0` — or a configuration that records no key at all — prints the floor as off rather than
# as `none`, which would read as a measurement nobody made.
# A value that is not a decimal number is no floor, and it is refused here rather than handed to jq: `--argjson` on a
# malformed value fails the whole program, and a report whose `calls:` line silently disappears is worse than one
# that says the floor is off. `1.` and `.` are refused; a leading zero (`05`) is read as 5, as jq reads it.
#
# The two figures the block could not state (issue #883): how much of the item clock the **gate** was, and how much of
# the run's window no item's wall covers. Both were read by hand out of `items/*/` — the phase line says where the
# spend went and not what share of the wall the gate is, and the window is the one clock neither the item walls nor
# the holds are a share of. Nothing is derived from a log here: the phase buckets, the item walls, the run's start and
# stop and the recorded holds are all in the state, and the report's own budget line already reads the same clock.
# Measured on the run of 2026-11-13T05:47:11Z: the gate 4 568 s of a 5 709 s item wall for #853 (80 %), 60.4 % for
# #865 and 58.8 % for #864, and 45 173 s of window against 22 925 s of item walls — 22 247 s (49.3 %) outside items.
calls_floor=$(loop_conf_value LOOP_ITEM_CALLS_PER_TURN_MIN)
printf '%s' "$calls_floor" | grep -Eq '^[0-9]+(\.[0-9]+)?$' || calls_floor=0
# The round before the gate is skipped when its own input is halved (issue #969), and the skip is a class of its own
# on the `review:` line, never `undecided` and never `never reviewed`. `undecided` means a round ran and did not
# answer, which a skipped round did not do — no child ran, so it has no verdict and no wall clock — and `never
# reviewed` reads as an item nobody paid a round for, which is what the skip's item would otherwise be counted as
# (`reviewRounds` is 0: no round of the review budget read it). The count is of **rounds**, read from the state's own
# step record (`run.sh` writes `pre-gate-review` with status `skip`, the status no other writer of that name uses), so
# it stands beside the item's class and not instead of it: an item whose first round then answered is counted there
# and its skipped round here, because the two figures answer two questions. A state written before the rule records no
# such step and prints the line it always printed.
trend=$(jq -r --argjson floor "$calls_floor" --argjson window "${window_secs:-null}" --argjson pause "$paused_secs" '
  def median:
    if length == 0 then null
    elif (length % 2) == 1 then .[(length / 2) | floor]
    else ((.[(length / 2) - 1] + .[length / 2]) / 2)
    end;
  def decided: . == "PASS" or . == "NOTES" or . == "FAIL" or . == "round2-ended";
  # Three figures about where the spend went (issue #759), each a count the state records: a duration in
  # milliseconds, printed in seconds below an hour and in hours above it, and a token count printed in Mtok to the
  # one decimal the per-item columns are read at.
  def dur: (. / 1000) | if . >= 3600 then ((. / 3600 * 10 | round) / 10 | "\(.) h")
                       else ((. * 10 | round) / 10 | "\(.) s") end;
  def mtok_n: ((. / 1000000 * 10 | round) / 10);
  def mtok: (. | mtok_n | "\(.) Mtok");
  def mib: ((. / 1048576 * 10 | round) / 10 | "\(.) MiB");
  def items_n: if . == 1 then "1 item" else "\(.) items" end;
  # How many rounds of the run were handed a part its own input cap cut (issue #936): the count of items whose record
  # carries the scale run.sh measured over the three parts of that round (metrics.reviewInput, written by state.sh
  # done --review-input). An empty record is no cut, so a state written before the field existed records none, and a
  # run whose parts were all under the cap prints the line it always printed.
  def cut_note: if . == 0 then "" else " (\(.) truncated)" end;
  ([.items[] | {i: .issue, v: (.metrics.reviewVerdict // ""), r: (.metrics.reviewRounds // 0), cut: ((.metrics.reviewInput // "") != "")}]) as $all
  | ([.steps[]? | select(.name == "pre-gate-review" and .status == "skip") | .issue] | unique) as $skippedIssues
  | ([$all[] | . + {skip: ((.i as $x | $skippedIssues | index($x)) != null)}]) as $it
  | ([.items[] | .metrics.wallSeconds | select(. != null)] | sort) as $walls
  | [$it[] | select(.v | decided)] as $decided
  | [$it[] | select((.v == "PASS" or .v == "NOTES") and .r == 1)] as $first
  | [$it[] | select((.r >= 1) and ((.v | decided) | not))] as $undecided
  | [$it[] | select(.r == 0 and (.skip | not))] as $never
  | ([$it[] | select(.skip)] | length) as $skipCount
  | ([$it[] | select(.cut)] | length) as $cut
  | ([$it[] | select(.v != "")] | length) as $withVerdict
  | (if $skipCount == 0 then "" else " · \($skipCount) pre-gate round\(if $skipCount == 1 then "" else "s" end) skipped" end) as $skip_note
  | ( if $withVerdict == 0 and ([$it[] | select(.r >= 1)] | length) > 0
        then "- · this state records no review verdict — it was written before the report read one"
      elif ($decided | length) == 0
        then "- · no round of this run ended in a verdict · \($undecided | length) undecided · \($never | length) never reviewed\($skip_note)"
      else "\($first | length)/\($decided | length) first rounds passed\($cut | cut_note) · \($undecided | length) undecided · \($never | length) never reviewed\($skip_note)" end ) as $review
  | ( if ($walls | length) == 0 then "- · no item recorded a wall time"
      else "median \(($walls | median) | round) s (min \(($walls[0]) | round), max \(($walls[-1]) | round)) · \($walls | length) items" end ) as $wall
  | ([.items[]
      | select((.metrics.calls // null) != null and (.metrics.turns // 0) > 0)
      | {i: .issue, c: .metrics.calls, t: .metrics.turns,
         r: ((.metrics.calls / .metrics.turns) * 100 | round | . / 100)}]) as $calls
  | ( if ($calls | length) == 0 then
        # A state written before this figure existed records tokens for its items and no counts, and a dash with
        # the wrong reason would read as a run of items that answered without a tool — the distinction the review
        # rate dash already makes between "nobody measured" and "this state predates the field".
        if ([.items[] | select(.metrics.tokens != null)] | length) > 0
          then "- · this state records no calls or turns — it was written before the report read them"
          else "- · no item recorded a turn" end
      else ([$calls[].c] | add) as $tc
        | ([$calls[].t] | add) as $tt
        | (((($tc / $tt) * 100) | round | . / 100)) as $ratio
        | ( if $floor > 0
              then ([$calls[] | select(.r < $floor) | "#\(.i) \(.r)"]) as $below
                | "\($ratio) calls per turn (\($tc) calls / \($tt) turns) · "
                  + (if ($below | length) == 0
                       then "none below the recorded floor of \($floor) per turn"
                       else "below the recorded floor of \($floor) per turn: \($below | join(" · "))" end)
              else "\($ratio) calls per turn (\($tc) calls / \($tt) turns) · floor off — LOOP_ITEM_CALLS_PER_TURN_MIN records \($floor), so no item is flagged"
              end )
      end ) as $callline
  # What the shape above cannot show is the rule the worker prompt has stated since #246 and nothing counted (issue
  # #814): a path a child has already read is cited rather than opened again. `tools/loop-spend.py` measures it
  # offline (`LOOP-SPEND-READS calls= duplicate=`), and until the state recorded it the report could not say whether
  # an item followed the rule or ignored it. Since #925 the rule counts the second read itself, and its own figure prints
  # beside this one (`$rrline`), so the pair says how often the rule fired beside what the stream would have said anyway. The line prints the run repeats with the file reads they are a share
  # of, the characters the repeats hold in their own results, how many of those the repeat rule withheld from the
  # the child (issue #831) as a share of those characters (issue #866), and the item that repeated most — the same
  # three-part shape the calls line prints. The two halves are kept apart because since #685 they are different numbers:
  # the rule replaces a repeat with one line, so the characters a repeat result holds are either material the child
  # never saw or material it did, and the single figure called `re-injected` said the second about both. Since #866 the
  # withheld volume prints as the share of the repeat results it is the withheld part of: apart, the first figure read as
  # waste and the second as a number nothing was a share of, and neither said whether the rule agreed with the reads it
  # saw. The share may read above 100 % since #858, because the ledger the rule measures a read against is the item
  # ledger: a path the worker read and the gate child read again is withheld and is not in `dupChars`, which counts a
  # repeat within one session alone.
  # The repeat count is no waste either: a repeat is keyed by the session and the path and its arguments name no range,
  # so a 786-line diff read as `lines:1-200`, `96-300`, `200-400` … is five repeats of a path the session holds, though
  # together they are that file read once and every window carries text the session did not have. Reading the share keeps
  # the figure in its place: a low share says the rule had nothing to withhold, not that it failed, and a high repeat
  # count is no saving to buy with a lower result bound — halving that bound roughly doubles the window count the same
  # lever means to cut. A **warning,
  # never a stop**: no key gates it, no item outcome reads it — the arm `LOOP_REPEAT_READ` records (issue #925) decides
  # what a second read is *answered with*, and what it withholds is the text of a result, not the outcome of an item. The
  # absence is told apart from its null: a record
  # written before the figure existed has no `dupReads` key at all, while one of this era that met an item which opened
  # no file has it as `null` — and the two dashes say which of the two it is.
  # …and the count the rule itself kept (issue #925). Until it, the sentence above was the whole of the rule, and it lost:
  # over the run behind that issue 2 167 of 2 987 reads (72.5 %) were a second read of a path the item had already read.
  # So a second read of a path a **child** was handed is counted where it is answered (`tools/pi-trim-result.mjs`),
  # written beside the stream of the item, and recorded as `metrics.repeatReads`. It is the figure of the rule itself and
  # a re-reading of the stream: `dupReads` counts a repeat a *session* had, this counts one a *child* was handed, and they
  # differ where a child other than the one that read a path reads it. It prints beside `dupReads`, never as the same
  # figure; a record that was read and holds no second read says 0, a state written before the figure existed says so, and
  # the two do not print the same words.
  | ([.items[] | .metrics.repeatReads | select(. != null)]) as $rr
  | ( if ($rr | length) == 0 then
        (if ([.items[] | select((.metrics | has("repeatReads")) | not)] | length) > 0
              and ([.items[] | select(.metrics.tokens != null or (.metrics.calls // null) != null)] | length) > 0
           then "the repeat-read count is unrecorded — this state predates the figure"
           else "the rule counted no second read" end)
      else ([$rr[]] | add) as $rs
        | "\($rs) second read\(if $rs == 1 then "" else "s" end) counted by the repeat-read rule"
      end ) as $rrline
  | ([.items[]
      | select((.metrics.dupReads // null) != null and (.metrics.reads // 0) > 0)
      | {i: .issue, d: .metrics.dupReads, r: .metrics.reads, c: (.metrics.dupChars // 0),
         w: (.metrics.withheld.chars // null)}]) as $dups
  | ( if ($dups | length) == 0 then
        if ([.items[] | select((.metrics | has("dupReads")) | not)] | length) > 0
           and ([.items[] | select(.metrics.tokens != null or (.metrics.calls // null) != null)] | length) > 0
          then "- · this state records no repeat reads — it was written before the report counted them"
          else "- · no item recorded a file read" end
      else ([$dups[].d] | add) as $td
        | ([$dups[].r] | add) as $tr
        | ([$dups[].c] | add) as $tc
        | if $tr == 0 then "- · no item recorded a file read"
          elif $td == 0 then "\($td) of \($tr) file reads were a second read of a path the session already had · no item repeated a path"
          else ([$dups[] | select(.w != null) | .w]) as $w
            | ( if ($w | length) == 0
                  then "the withheld share of the repeat rule is unrecorded — this state predates the figure"
                  else ($w | add) as $ws
                    | "\($ws) chars withheld by the repeat rule"
                      + ( if $tc > 0
                            then " (\(((($ws * 1000) / $tc) | round) / 10) % of the repeat results)"
                            else " · the repeat results hold no characters, so the withheld volume is no share of them"
                          end )
                  end ) as $wline
            | "\($td) of \($tr) file reads were a second read of a path the session already had (\((($td / $tr) * 100) | round) %) · \($tc) chars in the repeat results · \($wline) · worst \(([$dups[] | select(.d > 0)] | max_by(.d)) | "#\(.i) \(.d) of \(.r)")"
          end
      end ) as $readsbase
  | "\($readsbase) · \($rrline)" as $readsline
  # What each item spent its reading on (issue #1502). `reads` says how many times a child opened a file and `dupReads`
  # how many of those were a second read; neither says how much text came back, which is the spend a child that opens
  # `run.sh` (2 408 lines, ~43 700 tok) and `state.sh` (~31 400) pays before it reasons about its item — the three
  # biggest engine files are ~101 000 tokens, 40 % of the 250 000-token stop, and six items of the night of
  # 2026-12-18 ended `too-wide` having changed one or two files. The figure is the stream own: every tool result
  # records what it answered, so this is a sum over a stream the report already opens and not a second measurement.
  # The token count is the report own convention (`chars / 4`), named as an estimate because it is one.
  | ([.items[] | select(.metrics.readChars != null)
      | {i: .issue, c: .metrics.readChars, f: (.metrics.readFiles // [])}]) as $rv
  | ( if ($rv | length) == 0 then
        if ([.items[] | select((.metrics | has("readChars")) | not)] | length) > 0
           and ([.items[] | select(.metrics.tokens != null or (.metrics.calls // null) != null)] | length) > 0
          then "the read volume is unrecorded — this state predates the figure"
          else "no item recorded a file read" end
      else ([$rv[].c] | add) as $tc
        | "\($tc) chars (~\((($tc / 4) | floor)) tok) over \($rv | length) item\(if ($rv | length) == 1 then "" else "s" end)"
          + ([$rv[]
              | "\n      #\(.i) \(.c) chars (~\(((.c / 4) | floor)) tok)"
                + (if (.f | length) == 0 then " · it named no path"
                   else " · " + ([.f[] | "\(.path | split("/") | last) \(.chars)"] | join(", ")) end)] | join(""))
      end ) as $readvolume
  # Where the clock and the tokens went (issue #759). Each figure is a sum over the items whose state holds it, so
  # the line names how many items it is over — a rate over 3 items and one over 227 are not the same claim. A bucket
  # nobody spent time in is left out of the phase line rather than printed as `0 s`, because a zero there reads as a
  # measurement that was made; the line below says when no gate ran at all.
  | ([.items[] | .metrics.phases | select(. != null)]) as $phs
  | ([.items[] | .metrics.roles | select(. != null)]) as $rol
  # The order the roles line prints is the trio it always printed followed by every other bucket the record holds
  # (issue #832): the bucket a turn no `session` record reaches is counted in is not one of the three, and a line over a
  # literal trio would drop it from a total the state already counts. Read off the records rather than declared here,
  # so a bucket a later reader adds prints without an edit to this file.
  | (["worker", "reviewer", "tail"]
     + ([$rol[] | keys[]] | unique
        | map(select(. as $k | (["worker", "reviewer", "tail"] | index($k)) == null)))) as $order
  # The clock the three buckets are a share of (issue #832): the wall is the sum of the items that recorded a phase
  # figure and a wall of their own, so the line prints the share the buckets are and the time they leave outside
  # both a turn and a tool — a denominator over the items that recorded a wall, never over the run window, which
  # also holds the landings and the holds. An item that recorded phases and no wall is in the numerator and not in
  # the denominator, so the two halves are over one set only where every item of it recorded a wall.
  | ([.items[] | select(.metrics.phases != null) | .metrics.wallSeconds | select(. != null)] | add) as $phsWall
  | ([.items[] | .metrics.afterGate | select(. != null)]) as $gt
  # How much of that gate a child paid outside `gate.sh` (issue #857). The bucket holds every call that ran a check the
  # map names — whoever started it — so the line names the part of it that no gate run paid; on item #849 the four
  # largest such calls are 674 s, all four standing before its `gate.sh` call. A programme run **whole** no longer
  # counts here (issue #937): a suite run by hand is the gate work under another name, so only the calls narrowed to
  # one case — the iteration the child owes — are named. The field is `null` where no child ran one, so a run of none
  # adds no clause rather than `0 s`.
  | ([.items[] | .metrics.gateRepeat | select(. != null)]) as $rep
  | ([$rep[].ms] | add // 0) as $repMs
  | ([$rep[].calls] | add // 0) as $repCalls
  | ( if $repMs > 0
        then " · \($repMs | dur) of that gate was \($repCalls) check\(if $repCalls == 1 then "" else "s" end) a child ran itself"
      else "" end ) as $repnote
  # What a state written before this figure existed holds instead: some spend and no split at all. That is a
  # different answer from a run whose items measured nothing, the distinction the calls line already makes.
  | ([.items[] | select(.metrics.tokens != null or (.metrics.roles // null) != null)] | length) as $hasSpend
  | ([.items[] | select((.metrics.phases // null) != null or (.metrics.roles // null) != null)] | length) as $splitAny
  | ( if ($phs | length) == 0 then
        (if $hasSpend > 0
          then "- · this state records no phase durations — it was written before the report read them"
          else "- · no item recorded a phase duration" end)
      else ([{n: "model", ms: ([$phs[].modelMs] | add)},
             {n: "gate", ms: ([$phs[].gateMs] | add)},
             {n: "other", ms: ([$phs[].otherMs] | add)}]
            | map(select(.ms > 0))) as $b
        | ([$b[].ms] | add) as $total
        | ( if $phsWall != null and $phsWall > 0 then
              ", \(((($total / 1000) / $phsWall) * 100 | round)) % of the \(($phsWall * 1000) | dur) of item wall — \(((($phsWall * 1000) - $total) | if . < 0 then 0 else . end) | dur) of it in neither a turn nor a tool"
            else " — no item wall recorded to read it against" end ) as $wallnote
        | if ($b | length) == 1 then "\($b[0].n) \($b[0].ms | dur) over \($phs | length | items_n)\($wallnote)\($repnote)"
          else "\($b | map("\(.n) \(.ms | dur)") | join(" · ")) · \($total | dur) over \($phs | length | items_n)\($wallnote)\($repnote)"
          end
      end ) as $phaseline
  # How much of the item clock the gate was (issue #883), over the items that recorded both a gate bucket and a wall:
  # a record whose phases hold no gate time is a run in which no gate ran, not a share of zero, and it prints as the
  # dash with its reason like every other figure nobody measured. The share is printed in tenths where the run-level
  # line prints whole percent, because the figures this number exists to compare were read off the archive items and
  # two of them — 60.4 % and 58.8 % — are told apart by the tenth.
  | ([.items[]
      | select((.metrics.phases.gateMs // 0) > 0 and (.metrics.wallSeconds // 0) > 0)
      | {i: .issue, g: .metrics.phases.gateMs, w: (.metrics.wallSeconds * 1000)}]) as $gs
  | ( if ($gs | length) == 0 then
        (if ($phs | length) == 0 then
           (if $hasSpend > 0
             then "- · this state records no phase durations — it was written before the report read them"
             else "- · no item recorded a phase duration, so no item holds a gate bucket to take a share of" end)
         else "- · no item of this run spent time in a gate" end)
      else ([$gs[].g] | add) as $tg
        | ([$gs[].w] | add) as $tw
        | ($gs | map(. + {s: (((.g * 1000) / .w) | round | . / 10)}) | sort_by(-.s)) as $shares
        | "\((($tg * 1000 / $tw) | round | . / 10)) % — \($tg | dur) of the \($tw | dur) of item wall over \($gs | length | items_n) · worst \($shares[0:2] | map("#\(.i) \(.s) %") | join(" · "))"
      end ) as $gateshare
  # The share of the run window that no item wall covers (issue #883): the window is the start and stop the run wrote
  # and the walls are the ones each item wrote, so the difference is the time the run spent on what it did between
  # items — the landings, the holds, the pre-screen. A wall that runs past the window is no share: the two records then
  # disagree and the line says which, rather than printing a negative figure or a share that hides it.
  | ( if $window == null then
        "- · this state records no run window — the run has not stopped, or its record carries no start and stop to measure"
      elif ($walls | length) == 0 then
        "- · the run recorded a \($window * 1000 | dur) window and no item recorded a wall, so nothing is inside it"
      else (($walls | add // 0) * 1000) as $ims
        | ($window * 1000) as $wms
        | (($wms - $ims) | if . < 0 then 0 else . end) as $out
        | "\(((($out * 1000) / $wms) | round | . / 10)) % — \($out | dur) of the \($wms | dur) window outside every item wall (\($ims | dur) over \($walls | length | items_n))"
          + (if $pause > 0 then " · \($pause * 1000 | dur) of it a recorded wait" else "" end)
          + (if $ims > $wms then " · the item walls sum to more than the window — the two records disagree" else "" end)
      end ) as $outside
  | ( if ($rol | length) == 0 then
        (if $hasSpend > 0
          then "- · this state records no role split — it was written before the report read one"
          else "- · no item recorded a session role" end)
      # An item that recorded the model a role answered with prints one row per (role, model) tally (issue #823). The
      # tokens of a role no model explained — the default command, an older harness — keep a row of the role alone,
      # because the proposal of the item says such a role needs no label and the rows the line prints must still add
      # up to the total it is over. A tally of zero is no row: a turn that named a model and spent nothing is not a
      # measurement.
      elif ([.items[] | .metrics.roleModels | select(. != null)] | length) > 0 then
        ([.items[] | .metrics.roleModels | select(. != null)]) as $rm
        | ($order
           | map(. as $r
                 | ([$rm[] | .[$r] // {}]
                    | reduce .[] as $o ({}; reduce ($o | to_entries[]) as $e (.;
                        .[$e.key] = ((.[$e.key] // 0) + $e.value)))) as $sum
                 | ($sum | to_entries | map({role: $r, model: .key, tok: .value}))
                   + [{role: $r, model: null,
                       tok: (([$rol[] | (.[$r] // 0)] | add // 0) - ([$sum[]] | add // 0))}]
                 | .[])
           | map(select(.tok > 0))) as $rows
        | if ($rows | length) == 0 then "- · no item recorded a session that reported tokens"
          else "\($rows | map(if .model == null then "\(.role) \(.tok | mtok)"
                              else "\(.role) (\(.model)) \(.tok | mtok)" end) | join(" · ")) · \(([$rows[].tok] | add) | mtok) over \($rol | length | items_n)"
          end
      else ($order
            | map(. as $r | {role: $r, tok: ([$rol[] | .[$r] | select(. != null)] | add)})
            | map(select(.tok != null))) as $by
        | if ($by | length) == 0 then "- · no item recorded a session that reported tokens"
          elif ($by | length) == 1 then "\($by[0].role) \($by[0].tok | mtok) over \($rol | length | items_n)"
          else "\($by | map("\(.role) \(.tok | mtok)") | join(" · ")) · \(([$by[].tok] | add) | mtok) over \($rol | length | items_n)"
          end
      end ) as $roleline
  # The share after the first gate has both halves in the state (`tokens` and `total`, over the sessions that ran a
  # gate), so the line prints the percentage with the two numbers it is a percentage of — the rule the review rate
  # keeps for its own figures.
  | ( if ($gt | length) == 0 then
        (if $splitAny == 0 and $hasSpend > 0
          then "- · this state records no gate share — it was written before the report read one"
          else "- · no item of this run ran a gate in its stream" end)
      else ([$gt[].tokens] | add // 0) as $a
        | ([$gt[].total] | add // 0) as $tot
        | ([$gt[].sessions] | add // 0) as $n
        | if $tot == 0 then "- · the items that ran a gate reported no tokens"
          else "\((($a / $tot) * 100) | round) % — \($a | mtok_n) of \($tot | mtok_n) Mtok, from the first gate of \($n) session\(if $n == 1 then "" else "s" end)"
          end
      end ) as $gateline
  # What the figures above cannot show (issue #841): a stream the child outgrew was rotated, and the record the
  # adapter wrote first states what went — its `turn_end` records, and the bytes that rotation removed. Every figure
  # summed from that stream is a lower bound, and the state now carries the record beside them, so the line names
  # the items whose figures are short, with the figure each dropped: the totals would print the same whether
  # one item was cut or nine (measured on the run of 2026-11-09T21:42:41Z: nine of fifteen, 1 697 dropped turns
  # against the 1 372 the state recorded). The two figures are read from **two** selections and the line names both,
  # because a rotation that removed only deltas leaves a stream the bound cut and no figure of it short: the turns
  # and the item list are the items that lost a turn, while the bytes are summed over every item whose stream
  # carries a rotation record — that figure is what the bound was about, and summing it over the truncated items
  # alone under-reported the run and read as a total (the second reading of issue #841). The absence of the field is told
  # apart from its null, as every other line here does: a record written before this figure existed has no
  # `streamRotation` key at all, while one of this era that met a run whose streams stayed inside their bound has
  # it as `null`. A **warning, never a stop**: nothing reads it to end a child.
  #
  # Since issue #971 the fallback summarises the oldest turns instead of dropping them, so a record of this era names
  # `turnsSummarised` and `turnsKept` and the line prints the pair rather than the word "lower bound": the reader can
  # correct the figures by the denominator the record states. A record written before the pair existed keeps the
  # wording it was written for, told apart by the absence of the pair rather than by a zero.
  | ([.items[] | select(.metrics.streamRotation != null)
      | {i: .issue, b: (.metrics.streamRotation.droppedBytes // 0)}]) as $rot
  | ([.items[] | select((.metrics.streamRotation.turnsSummarised // 0) > 0)
      | {i: .issue, s: .metrics.streamRotation.turnsSummarised, k: (.metrics.streamRotation.turnsKept // 0)}]
      | sort_by(-.s)) as $summ
  | ([.items[] | select((.metrics.streamRotation.droppedTurnEnds // 0) > 0)
      | {i: .issue, t: .metrics.streamRotation.droppedTurnEnds}] | sort_by(-.t)) as $trunc
  | ([.items[] | select((.metrics | has("streamRotation")) | not)] | length) as $rotless
  | ( if ($rot | length) == 0 then
        if $rotless > 0
          then "- · this state records no stream rotation — it was written before the report counted one"
          else "- · no item had its stream rotated" end
      elif ($summ | length) > 0 then
        "\($summ | length) of \(.items | length) items summarised turns — \([$summ[].s] | add) of \([$summ[] | (.s + .k)] | add) turns summarised, \([$summ[].k] | add) kept in full, and \([$rot[].b] | add | mib) removed by the \($rot | length) rotated stream\(if ($rot | length) == 1 then "" else "s" end) · "
          + "\([$summ[] | "#\(.i) \(.s) summarised, \(.k) kept"] | join(" · "))"
      elif ($trunc | length) == 0 then
        "no figure of this run is a lower bound — \([$rot[].b] | add | mib) removed by the \($rot | length) rotated stream\(if ($rot | length) == 1 then "" else "s" end), no turn dropped · "
          + "\([$rot[] | "#\(.i)"] | join(" · "))"
      else "\($trunc | length) of \(.items | length) items \(if ($trunc | length) == 1 then "is" else "are" end)"
           + " a lower bound — \([$trunc[].t] | add) turns dropped and \([$rot[].b] | add | mib) removed by the \($rot | length) rotated stream\(if ($rot | length) == 1 then "" else "s" end) · "
           + "\([$trunc[] | "#\(.i) \(.t)"] | join(" · "))"
      end ) as $truncline
  # What the run closed over (issue #811). A close over a red gate carries the clause it was waived with, and this
  # is the count the issue asks for: the waived closes out of the closed items, with each suite a waiver named,
  # because the per-suite total is what tells a flaky suite from a broken one. The absence of the field is told
  # apart from its null, as every other line here does: a record written before the field existed has no
  # `gateWaived` key at all, while one of this era that closed over a gate that passed has it as `null`.
  | ([.items[] | select(.result == "done")] | length) as $closedItems
  | ([.items[] | select(.result == "done" and (.metrics.gateWaived // "") != "")
      | (if (.metrics.gateWaivedSuite // "") == "" then "-" else .metrics.gateWaivedSuite end)]) as $waived
  | ( if ($waived | length) > 0 then
        "\($waived | length) of \($closedItems) closed items (\($waived | group_by(.) | map("\(.[0]) ×\(length)") | join(", "))) · the gate did not pass"
      elif $closedItems == 0 then "- · no item of this run closed"
      elif ([.items[] | select(.result == "done" and ((.metrics | has("gateWaived")) | not))] | length) > 0
        then "- · this state records no gate waiver — it was written before the report counted one"
      else "0 of \($closedItems) closed items · no close was over a gate that did not pass"
      end ) as $waivedline
  # Which tree fails the case a red gate named (issue #853). The field is written beside the waiver fields, so the
  # absence of the key is told apart from its null exactly as `gateWaived` is: a record written before the field
  # existed carries no `gateAttribution` key at all, while one of this era whose gate passed carries it as `null`.
  | ([.items[] | select(.metrics | has("gateAttribution"))] | length) as $attributableItems
  | ([.items[] | select((.metrics.gateAttribution // "") != "") | .metrics.gateAttribution]) as $attribution
  | ( if ($attribution | length) > 0 then
        "\($attribution | length) of \($attributableItems) items recorded which tree fails the case their gate named (\($attribution | group_by(.) | map("\(.[0]) ×\(length)") | join(", "))) · the answer beside the block"
      elif $attributableItems == 0
        then "- · this state records no gate attribution — it was written before the report counted one"
      else "0 of \($attributableItems) items recorded which tree fails the case their gate named · no red gate was attributed"
      end ) as $attributionline
  # What the run paid twice (issue #970): the items whose change child exited 0 and wrote no line the run reads, and
  # which were therefore asked once more. The step the retry records belongs to the item and not to a run-wide
  # counter, so the count is read from the record and an item that answered at the first asking is not in it.
  | ([(.steps // [])[] | select(.name == "worker-answer-retry") | .issue] | unique) as $retried
  | ( if ($retried | length) == 0 then "0 of \(.items | length) items were asked their change child twice"
      else "\($retried | length) of \(.items | length) items were asked their change child twice · \($retried | map("#\(.)") | join(" · "))"
      end ) as $retriedline
  | "  review: \($review)\n  waived: \($waivedline)\n  attributed: \($attributionline)\n  retried: \($retriedline)\n  wall:   \($wall)\n  calls:  \($callline)\n  reads:  \($readsline)\n  volume: \($readvolume)\n  phases: \($phaseline)\n  gate share: \($gateshare)\n  outside items: \($outside)\n  roles:  \($roleline)\n  after the first gate: \($gateline)\n  truncated: \($truncline)"
' "$state_file")
printf '\n'
printf "trend — this run's own items; no rate is green or red in one run:\n"
printf '%s\n' "$trend"
# A landing whose commit the base's remote-tracking branch does not carry is not a landing (issue #1464): the
# record already holds `merged.sha`, so the comparison costs one ancestry read per landing and nothing new is
# measured. A sha the tree cannot resolve, a record with no sha, or a tree with no remote-tracking ref is left
# to the line's existing reading, and the report never fails on the comparison.
landing_remote_ref="refs/remotes/origin/$(loop_base_ref)"
unpublished_rows=""
if git -C "$LOOP_ROOT" rev-parse --verify --quiet "$landing_remote_ref" >/dev/null 2>&1; then
  while IFS=$'\t' read -r issue branch sha; do
    [ -n "$sha" ] || continue
    git -C "$LOOP_ROOT" rev-parse --verify --quiet "${sha}^{commit}" >/dev/null 2>&1 || continue
    if ! git -C "$LOOP_ROOT" merge-base --is-ancestor "${sha}^{commit}" "$landing_remote_ref" >/dev/null 2>&1; then
      unpublished_rows="$unpublished_rows$issue"$'\t'"$branch"$'\t'"$sha"$'\n'
    fi
  done < <(jq -r '.items[] | select((.merged.branch // "") != "" and (.merged.sha // "") != "") | [.issue, .merged.branch, .merged.sha] | @tsv' "$state_file")
fi
unpublished=$(printf '%s' "$unpublished_rows" | jq -R -s 'split("\n") | map(select(length > 0) | split("\t") | {issue: .[0], branch: .[1], sha: .[2]})')
landings=$(jq -r --argjson unpublished "$unpublished" '
  ([ $unpublished[] | .issue ]) as $unpub_issues
  | [ .items[] | select((.merged.branch // "") != "") ] as $all
  | [ $all[] | select((.issue | tostring) as $i | ($unpub_issues | index($i)) == null) ] as $l
  | ([ $l[] | select(.landedReddenedMain != null) ]) as $scored
  | ([ $l[] | select(.landedReddenedMain == true) ] | length) as $red
  | ([ $l[] | select((.merged.sha // "") != "" and .landedReddenedMain == null) ] | length) as $unscored
  | ([ $l[] | select((.merged.sha // "") == "" and .landedReddenedMain == null) ] | length) as $noCommit
  | ( if $unscored > 0 then " · \($unscored) unscored" else "" end ) as $u
  | ( if $noCommit > 0 then " · \($noCommit) records no commit" else "" end ) as $n
  | ( if ($unpublished | length) > 0 then
        " · \($unpublished | length) unpublished (\($unpublished | map("#\(.issue) \(.branch) \(.sha[0:9])") | join(", ")))"
      else "" end ) as $p
  | if ($all | length) == 0 then "- · no item of this run landed"
    elif ($l | length) == 0 then "- · no landing is published\($p)"
    elif ($scored | length) == 0 then "- · no landing is scored yet\($u)\($n)\($p)"
    else "\($red) of \($scored | length) reddened main\($u)\($n)\($p)" end
' "$state_file")
printf '  landings: %s\n' "$landings"

# ── the actions the caller owes ───────────────────────────────────────────────────────────────────
# The report's third answer (#208). A count is not an answer: the caller has to know *which* decision is
# owed and what it asks, *which* branch carries work the base does not have and *whose* item it is, where
# the kept worktree is, and which item never got a gate result and where its transcript sits to say why.
# Every line comes from the state or from git — the same two sources as everything above it — and a
# question the state does not hold says where it is (`gh issue view <n>`) instead of inventing one.
printf '\n'
decisions() {
  jq -r --arg d "$(loop_role decisionAgent)" '
    (.items[] | select((.escalatedLabel // "") != "")
      | ["item", (.issue | tostring), .verdict, (.note // ""), (.metrics.rootCause // "")]),
    (.excluded[] | select($d != "" and .verdict == $d and (.mechanism // "") != "unmergeable")
      | ["excluded", (.issue | tostring), .verdict, (.reason // ""), (.evidence // "")])
    | @tsv' "$state_file"
}

# The item root is the loop root's `items` directory, and which directory that is depends on the shape of the state
# the caller named (issue #855). The state in place sits in the loop root (`lib.sh:154`), so its own directory holds
# `items`; the state a finished run is reported on is the copy `state.sh init` kept under `runs/` (`state.sh:183-199`,
# whose `RUNS_DIR` defaults to `<state dir>/runs`, `state.sh:109`), and the item directories never move with that copy.
# Both shapes are answered by the tree itself: the `items` directory beside the state, and where the state sits one
# level down, the one beside its parent. A tree holding neither keeps this file's own answer, `$state_dir/items`.
state_dir=$(dirname "$state_file")
item_root="$state_dir/items"
[ -d "$item_root" ] || item_root="$(dirname "$state_dir")/items"
actions=()
decide_n=0; decide_id=""
land_n=0; land_id=""
resume_n=0; resume_id=""
worktree_n=0; worktree_id=""
# The header the list opens with counts the same rows the list prints (#973): a counted row is appended through
# here, so a class's figure and its lines come from one reading and cannot disagree. The four classes are the ones
# the caller acts on — decide, land, resume and the worktree note; the labels a tracker refused, the gate an item
# never owed and the kept work of a record that carries no bound cut are arms of their own and are not counted.
action_add() { # action_add <class> <first path or issue> <line>
  actions[${#actions[@]}]="$3"
  case "$1" in
    decide) decide_n=$((decide_n + 1)); [ -n "$decide_id" ] || decide_id="$2" ;;
    land) land_n=$((land_n + 1)); [ -n "$land_id" ] || land_id="$2" ;;
    resume) resume_n=$((resume_n + 1)); [ -n "$resume_id" ] || resume_id="$2" ;;
    worktree) worktree_n=$((worktree_n + 1)); [ -n "$worktree_id" ] || worktree_id="$2" ;;
  esac
}

# A base branch ahead of its remote's base branch is a land the caller owes (issue #1788): the run refused before any
# item was worked and the publish command is what repairs it, so the report names it beside the other land rows rather
# than leaving it to the chain log. The branch and count come from the stop reason the run recorded.
base_ahead=$(printf '%s\n' "$stop_reason" |
  sed -n 's/^the base branch \([^ ]*\) is \([0-9][0-9]*\) commit(s) ahead of origin\/.*/\1 \2/p')
if [ -n "$base_ahead" ]; then
  base_ahead_branch=${base_ahead% *}
  base_ahead_count=${base_ahead##* }
  action_add land "$base_ahead_branch" \
    "land $base_ahead_branch onto origin/$base_ahead_branch — $base_ahead_count commit(s) the remote does not have — git -C $LOOP_ROOT push origin $base_ahead_branch"
fi

while IFS=$'\t' read -r kind issue verdict reason extra; do
  [ -n "${issue:-}" ] || continue
  # The question the run asked is the escalation's reason, and the state records it only where the
  # pre-screen produced it (an exclusion keeps `reason`); an item's escalation keeps the label it wrote
  # and the item's own note. Where neither holds the text, the action names the place it does.
  question="$reason"
  [ -n "$question" ] || question="$extra"
  case "$kind" in
    item) line="decide #$issue — the run escalated it ($verdict)" ;;
    *) line="decide #$issue — the pre-screen refused it ($verdict)" ;;
  esac
  if [ -n "$question" ]; then
    line="$line: $question · the comment itself: gh issue view $issue"
  else
    line="$line: the run's state does not hold the question — gh issue view $issue"
  fi
  action_add decide "#$issue" "$line"
done < <(decisions)

# An item a merge refused is the one block whose work is finished and whose landing is a command (issue #863): the
# run writes `stopReason: unmergeable` when the branch it committed could not be merged onto the base, and the
# item's decision line then quoted the refusal and nothing a caller could run. Measured on the run of
# 2026-11-11T20:36:10Z, action 1 for #859: a green gate (`tests=245 failures=0 errors=0`), review round 1 PASS, five
# commits on the branch and 9.8 M tokens spent, and the line told a person to decide. The branch the refusal names,
# the count the branch arm below takes by patch identity, and the paths the refusal listed are what the repair needs.
# The landing is one line: the branch this arm names is skipped by the branch arm below, because a branch printed
# twice is the defect #850 fixed, and a refused landing is not two landings. The item's `decide` line stays where the
# run escalated it, because a decision the run wrote is a question beside the repair and not a second landing.
#
# The two halves are read from the record the run wrote (issue #883), not from the note it quoted: `mergeRefused.branch`
# and `mergeRefused.paths` are written at the refusal (`run.sh` `merge_committed_branch`, `state.sh done
# --merge-refused-branch/--merge-refused-path`), so the landing this report prints is the landing the run took. A
# state written before that field existed carries no `mergeRefused` key, and its note is parsed as it always was —
# that arm says on the line that the refusal is a derivation and not a reading, because a note is prose the writer
# composed and a reader that re-parses it can print a landing the run did not record.
unmergeable_branches=" "
while IFS= read -r issue; do
  [ -n "${issue:-}" ] || continue
  note=$(jq -r --argjson i "$issue" '[.items[] | select(.issue == $i)][0].note // ""' "$state_file")
  refused=$(jq -r --argjson i "$issue" '
    ([.items[] | select(.issue == $i)][0]) as $it
    | (if ($it | has("mergeRefused")) | not then "absent"
       elif ($it.mergeRefused.branch // "") == "" then "empty"
       else "record" end) as $kind
    | [$kind, ($it.mergeRefused.branch // "")] | @tsv' "$state_file")
  IFS=$'\t' read -r refusal_kind refused_branch <<< "$refused"
  # The refusal names the branch, and a record carries it: the branch may have been swept since — the run of
  # 2026-11-11T20:36:10Z no longer holds #859's — so a state that records none falls back to the note it quoted, and
  # then to the branch git still has.
  if [ "$refusal_kind" = record ]; then
    branch="$refused_branch"
  else
    branch=$(printf '%s' "$note" | sed -n 's#.*the branch \([^ ]*\) could not be merged onto the base.*#\1#p')
  fi
  if [ -z "$branch" ]; then
    branch=$(printf '%s\n' "$branch_table" | awk -F'\t' -v i="$issue" 'index($1, "fix/issue-" i "-") == 1 { print $1; exit }')
  fi
  [ -n "$branch" ] || continue
  unmergeable_branches="$unmergeable_branches$branch "
  ahead=$(printf '%s\n' "$branch_table" | awk -F'\t' -v b="$branch" '$1 == b { print $2; exit }')
  case "${ahead:-}" in
    ''|*[!0-9]*) carried="the branch is not in this tree" ;;
    0) carried="nothing — the base already carries its patches" ;;
    *) carried="$ahead commit(s) the base does not have" ;;
  esac
  # The paths the refusal named, as the refusal wrote them — `worktree.sh` prints `git status --porcelain` after its
  # `onto the base:` and the run records those lines with the branch (issue #883), so the caller sees which dirt
  # refused the landing without running anything first. A state written before the record existed is read out of the
  # note: the state holds those newlines as newlines, a line that went through `@tsv` holds them as `\n`, and both
  # are read by converting the escapes before the lines are taken.
  if [ "$refusal_kind" = record ]; then
    named=$(jq -r --argjson i "$issue" '([.items[] | select(.issue == $i)][0].mergeRefused.paths // []) | .[]' "$state_file" |
      sed '/^[[:space:]]*$/d')
  else
    named=$(printf '%s\n' "$note" | sed 's#\\n#\n#g' | awk 'f { print } /onto the base:/ { f = 1 }' | sed '/^[[:space:]]*$/d')
  fi
  paths=$(printf '%s\n' "$named" | awk 'NR > 1 { printf ", " } { printf "%s", $0 }')
  path_count=$(printf '%s\n' "$named" | grep -c . || true)
  repair=""
  case "$path_count" in
    ''|0) ;;
    *) repair=" — after the $path_count path(s) its refusal named are cleared ($paths) — git -C $LOOP_ROOT status --porcelain lists them" ;;
  esac
  derived=""
  [ "$refusal_kind" = record ] ||
    derived=" · this state records no refusal — its branch and paths are re-derived from the note, not read from a record"
  action_add land "$branch" "land $branch onto the base — $carried — item #$issue — git -C $LOOP_ROOT merge --ff-only $branch$repair$derived"
done < <(jq -r '.items[] | select((.stopReason // "") == "unmergeable") | .issue' "$state_file")

# The branches are read from git, and a branch is an action because of what it *carries*, not because it
# exists: `none` must never hide commits. What it carries was asked above, by patch identity — the loop
# lands work as `fix: … (#N)`, so a branch whose work is already on the base is not an ancestor of it, and
# ancestry named leftovers as landings for ever (issue #228). A range git cannot answer is named rather than
# counted as zero.
while IFS=$'\t' read -r branch ahead; do
  [ -n "$branch" ] || continue
  [ "$ahead" -gt 0 ] || continue
  # A branch a refused landing already names is that item's one line, and the arm above owns it (issue #863).
  case "$unmergeable_branches" in *" $branch "*) continue ;; esac
  owner=$(printf '%s' "$branch" | sed -n 's#^fix/issue-\([0-9][0-9]*\)-.*#\1#p' | head -1)
  if [ -z "$owner" ]; then
    owner=$(jq -r --arg b "$branch" '[.items[] | select((.merged.branch // "") == $b) | .issue] | (.[0] // "")' "$state_file")
  fi
  # A branch the forge does not hold is wip nobody may land (issue #1765): the local repository keeps the
  # branches a loop attempt left, but only a published branch is one a caller can land.
  git -C "$LOOP_ROOT" ls-remote --exit-code --heads origin "refs/heads/$branch" >/dev/null 2>&1 || continue
  # A branch whose item already landed on the base is superseded (issue #1765): a base commit naming the
  # item is the landing a competing branch may not replace.
  if [ -n "$owner" ] && git -C "$LOOP_ROOT" log --format=%s "${base:-HEAD}" 2>/dev/null | grep -Fq "(#$owner)"; then
    continue
  fi
  if [ -n "$owner" ]; then
    action_add land "$branch" "land $branch — $ahead commit(s) the base does not have — item #$owner"
  else
    action_add land "$branch" "land $branch — $ahead commit(s) the base does not have — no item of this run owns it"
  fi
done <<< "$branch_table"

# A label write the tracker refused is an obligation no other source can discharge: the run recorded it, and the
# item's state on the tracker is stale in a way a reader who trusts only the tracker cannot see — an item with no
# decision at all where the run recorded one, or an in-progress mark on an item nothing is working (issue #279).
while IFS=$'\t' read -r issue failed; do
  [ -n "${issue:-}" ] || continue
  [ -n "${failed:-}" ] || continue
  actions[${#actions[@]}]="set #$issue's tracker state by hand — the run could not write $failed, so the item's state there is stale — gh issue view $issue"
done < <(jq -r '.items[] | select(((.labelFailures // []) | length) > 0)
  | [(.issue | tostring), ((.labelFailures // []) | join(" "))] | @tsv' "$state_file")

# An item that ended without a gate result is the one failure a caller cannot reconstruct from the table:
# the transcript beside its id says how far the item got. A `cut` is not that (issue #788): a gate of its own was
# never owed, because the run ended its child first, and the block below names it as the item to take up again.
# Neither is an item that recorded no change (issue #881): the skip arm records none (`run.sh`, the `--result skipped`
# record), so a `skipped` item carried an empty `metrics.gate` and was handed a gate to re-run that cannot exist —
# measured on the run of 2026-11-13T05:47:11Z, where #860, #706 and #861 each carried an empty `change` and an empty
# `metrics.gate`. The change is the field that says the item reached work a gate can measure, and the skip arm writes
# none; the closed arm carries one, the blocked arm usually does — over the 158 states in `.pi/issue-loop/runs/`, 46
# blocked items (90 records) hold an empty `change` beside an empty `gate`, a shape this line stops naming too.
while IFS=$'\t' read -r issue; do
  [ -n "${issue:-}" ] || continue
  actions[${#actions[@]}]="re-run the gate for #$issue — the run recorded no gate result — transcript $item_root/$issue/worker-report.md"
done < <(jq -r '.items[] | select(.result != "done") | select(.result != "falsified") | select(.result != "cut") | select((.change // "") != "") | select((.metrics.gate // "") == "") | .issue | tostring' "$state_file")

# The item the run's own bound ended is work and not a question (issue #788): it carries no decision label, so this is
# where a caller learns it is waiting — with the phase that was cut and the branch the attempt left, which the next
# run takes up. One item is one line, and the line is the resume line (issue #850): a `cut` is the result every bound
# the run enforces leaves on the item — the child clock, the turn bound, the token bound and the run's own deadline
# alike (`state.sh done --stop-reason`, and `run#childIsEndedAtTheRunsDeadline` reads the deadline's own record as
# `bound`) — so the patch a cut child left is named here, on the line that already names the item, and the recovery
# arm below is left to the record that carries kept work and no bound cut. Measured 2026-11-11T11:37:08Z: #847 and
# #839 were `cut` with `bound` and a leftover, and the report printed each of them twice — 2 of the 12 actions it
# listed — the second line saying the run's clock had ended them with 7 h 51 m of the run's budget still to go.
while IFS=$'\t' read -r issue note patch; do
  [ -n "${issue:-}" ] || continue
  # The note the run wrote already ends with the patch's own sentence (`run.sh:3433`, `:3499`), so the line appends it
  # only for a record whose note does not carry the path — a state written by hand, or by a tree older than #674. The
  # transcript the line names is the item's own directory under the loop root the state belongs to (`item_root`, issue
  # #855): the next run is handed the item and reads several files of it, so the directory is what its reader opens.
  kept=""
  if [ -n "$patch" ] && [ "${note#*"$patch"}" = "$note" ]; then
    kept=" · its work is kept at $patch"
  fi
  action_add resume "#$issue" "resume #$issue — the run ended a child of it at a bound, so no decision is owed — ${note:-the phase the bound cut is resumable}${kept} · transcript $item_root/$issue"
done < <(jq -r '.items[] | select(.result == "cut") | [(.issue | tostring), (.note // ""), (.leftover // "")] | @tsv' "$state_file")

# The work a child the run ended left is kept as a patch, and the item's own record names it (issue #674). An item the
# run's clock ended carries no decision label, so this line is the only place the report tells a caller that the run,
# not the item, ended it — and where the work it left is. Its guard is the record's result and not its patch (issue
# #850): the guard that read the patch named a cause the record does not carry, because a cut child's leftover is a
# consequence of the cut and not its cause, so the same item was listed twice. What is left here is the record that
# carries kept work and no bound cut — the shape a tree wrote before `cut` existed, whose end was that run's clock.
while IFS=$'\t' read -r issue patch; do
  [ -n "${issue:-}" ] || continue
  [ -n "${patch:-}" ] || continue
  actions[${#actions[@]}]="recover #$issue — the run's clock ended it and its work is kept at $patch"
done < <(jq -r '.items[] | select(.result != "cut") | select((.leftover // "") != "") | [(.issue | tostring), .leftover] | @tsv' "$state_file")

if [ -d "$LOOP_WORKTREE" ]; then
  action_add worktree "$LOOP_WORKTREE" "keep or remove the worktree $LOOP_WORKTREE — the next run reuses its warm build; --clean-worktree removes it at the end of a run"
fi

# `--actions` prints the numbered list alone, so the heading the default report opens the block with is not part of it.
if [ "$actions_only" -eq 1 ]; then exec 1>&3; fi
if [ "$actions_only" -eq 0 ]; then
  counts="decide $decide_n"
  [ "$decide_n" -eq 0 ] || counts="$counts ($decide_id)"
  counts="$counts · land $land_n"
  [ "$land_n" -eq 0 ] || counts="$counts ($land_id)"
  counts="$counts · resume $resume_n"
  [ "$resume_n" -eq 0 ] || counts="$counts ($resume_id)"
  counts="$counts · worktree $worktree_n"
  [ "$worktree_n" -eq 0 ] || counts="$counts ($worktree_id)"
  printf 'actions the caller owes: %s\n' "$counts"
fi
if [ "${#actions[@]}" -eq 0 ]; then
  # Empty only when every one of the eight sources was read and empty — not because a list was skipped.
  [ "$actions_only" -eq 1 ] || printf '  none — no decision, no branch carrying commits, no kept worktree, no gate left incomplete, no item ended at a bound, no leftover patch, no label write the tracker refused, no landing a merge refused\n'
else
  n=1
  for action in "${actions[@]}"; do
    printf '  %s. %s\n' "$n" "$action"
    n=$((n + 1))
  done
fi
