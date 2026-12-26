#!/usr/bin/env bash
# state-run.sh — the run's own verbs (issue #1503), sourced by the entry: the state it starts with, the two readers of
# it, the base's red, the condition that ended it, the wait that moved its deadline, the lock, and the landings it
# scores.
#
# None of these is about one item: `init` replaces the whole record, `hold` moves the budget's clock, `stop` names the
# end. The `--slot` a caller passes reaches them through the resolution in `state-common.sh`, so a second run's lock and
# state are the same code as the first's.
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/loop/lib.sh
source "$here/lib.sh"
# shellcheck source=tools/loop/state-common.sh
source "$here/state-common.sh"
cmd_init() {
  state_resolve
  local items="" minutes="" review="" may_close="" max_decisions="" max_review_rounds="" base="" owner_pid=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --items) need_value "$@"; items="${2:-}"; shift 2 ;;
      --minutes) need_value "$@"; minutes="${2:-}"; shift 2 ;;
      --review) need_value "$@"; review="${2:-}"; shift 2 ;;
      --may-close) need_value "$@"; may_close="${2:-}"; shift 2 ;;
      --max-decisions) need_value "$@"; max_decisions="${2:-}"; shift 2 ;;
      --max-review-rounds) need_value "$@"; max_review_rounds="${2:-}"; shift 2 ;;
      --base) need_value "$@"; base="${2:-}"; shift 2 ;;
      --owner-pid) need_value "$@"; owner_pid="${2:-}"; shift 2 ;;
      *) loop_die "init: unknown argument $1" ;;
    esac
  done
  # An omitted flag takes its recorded default from loop.conf — the budget is a file plus arguments,
  # never a dialogue (D2, D16).
  [ -n "$items" ] || items=$(loop_conf_value LOOP_ITEMS_DEFAULT)
  [ -n "$minutes" ] || minutes=$(loop_conf_value LOOP_MINUTES_DEFAULT)
  [ -n "$review" ] || review=$(loop_conf_value LOOP_REVIEW_DEFAULT)
  [ -n "$may_close" ] || may_close=$(loop_conf_value LOOP_MAY_CLOSE_DEFAULT)
  [ -n "$max_decisions" ] || max_decisions=$(loop_conf_value LOOP_MAX_DECISIONS_DEFAULT)
  [ -n "$max_review_rounds" ] || max_review_rounds=$(loop_conf_value LOOP_MAX_REVIEW_ROUNDS_DEFAULT)
  case "$items" in ''|*[!0-9]*) loop_die "init: --items must be a non-negative integer" ;; esac
  case "$minutes" in ''|*[!0-9]*) loop_die "init: --minutes must be a non-negative integer" ;; esac
  case "$max_decisions" in ''|*[!0-9]*) loop_die "init: --max-decisions must be a non-negative integer" ;; esac
  case "$max_review_rounds" in ''|*[!0-9]*|0) loop_die "init: --max-review-rounds must be a positive integer" ;; esac
  case "$review" in on|off) ;; *) loop_die "init: --review must be on or off" ;; esac
  case "$may_close" in yes|no) ;; *) loop_die "init: --may-close must be yes or no" ;; esac
  # The base every item descends from is the base *branch*'s commit, not whatever the project tree has checked
  # out (issue #301): a machine somebody works on is on a feature branch, so reading `HEAD` here made the run
  # record that branch's commit and refuse its own first item as a stale base — after the whole pre-screen had
  # been paid for. Every other reader names the base branch (`loop_base_ref`); the checkout is not one of them.
  # A base branch that does not resolve is named instead of silently replaced: the fallback is the pre-fix value,
  # and every later reader turns a missing ref into "nothing to compare" (`check_base` notes it and proceeds).
  if [ -z "$base" ]; then
    if ! base=$(git -C "$LOOP_ROOT" rev-parse --verify --quiet "$(loop_base_ref)"); then
      loop_note "init: the base branch '$(loop_base_ref)' does not resolve — the base is the checked-out commit; name this project's base branch in LOOP_BASE_REF"
      base=$(git -C "$LOOP_ROOT" rev-parse HEAD 2>/dev/null) ||
        loop_die "init: cannot read the base commit"
    fi
  fi

  # The process that writes this state is named in it, so a reader can tell a run that is going from one
  # that was killed: a run that recorded no stop and whose process is not running any more is the second,
  # and the report says so instead of calling it a run that is still going (measured 2026-10-22: the run
  # killed at 19:19 left a state that read "the run is still going" with 217 minutes of budget left). The
  # run names its own pid; without one, the lock's owner is the run that is writing the state.
  case "$owner_pid" in ''|*[!0-9]*) owner_pid=0 ;; esac
  if [ "$owner_pid" -eq 0 ] && [ -r "$LOCK_FILE/owner" ]; then
    owner_pid=$(tr -cd '0-9' < "$LOCK_FILE/owner" 2>/dev/null)
    case "$owner_pid" in ''|*[!0-9]*) owner_pid=0 ;; esac
  fi

  keep_replaced_state
  local started deadline
  # The bounds an item's numbers are read against travel with the numbers (issue #815). Every figure the report
  # prints for an item is a comparison: its `context` column against the stop that ended it, its tokens against
  # `LOOP_ITEM_TOKENS_WARN`, and its tool results against the character bound the adapter cuts them at. Those three
  # numbers used to live only in `tools/loop/loop.conf`, which is a line a person edits between runs — so a run at
  # another bound (the one experiment #791's 200 104-token cut asks for) left a state whose figures nobody could read
  # back as the figures of *that* bound. Recorded once, and `0` where the configuration records none.
  local tool_result_max context_warn context_max worker_prompt_max
  tool_result_max=$(recorded_bound LOOP_TOOL_RESULT_MAX_CHARS)
  context_warn=$(recorded_bound LOOP_ITEM_CONTEXT_WARN)
  context_max=$(recorded_bound LOOP_ITEM_CONTEXT_MAX)
  # The bound on the composed worker prompt is the fourth of them (issue #1082): the file every turn of an item
  # re-sends has a recorded size, and a run whose prompt was over it names both numbers — a reader comparing two
  # runs' sizes compares them against the bound each run recorded, not against the key as it stands today.
  worker_prompt_max=$(recorded_bound LOOP_WORKER_PROMPT_MAX_BYTES)
  started=$(now_epoch)
  deadline=$(( started + minutes * 60 ))
  write_state "$(jq -n \
    --argjson items "$items" --argjson minutes "$minutes" --argjson maxDecisions "$max_decisions" \
    --argjson maxReviewRounds "$max_review_rounds" --argjson ownerPid "$owner_pid" \
    --argjson started "$started" --argjson deadline "$deadline" \
    --argjson toolResultMaxChars "$tool_result_max" --argjson itemContextWarn "$context_warn" \
    --argjson itemContextMax "$context_max" --argjson workerPromptMaxBytes "$worker_prompt_max" \
    --arg review "$review" --arg mayClose "$may_close" --arg base "$base" \
    --arg startedAt "$(iso_utc "$started")" --arg deadlineAt "$(iso_utc "$deadline")" \
    '{run:{items:$items, minutes:$minutes, review:$review, mayClose:$mayClose,
           maxDecisions:$maxDecisions, maxReviewRounds:$maxReviewRounds, base:$base,
           toolResultMaxChars:$toolResultMaxChars, itemContextWarn:$itemContextWarn,
           itemContextMax:$itemContextMax, workerPromptMaxBytes:$workerPromptMaxBytes,
           ownerPid:$ownerPid,
           startedAt:$startedAt, startedEpoch:$started,
           deadlineAt:$deadlineAt, deadlineEpoch:$deadline, holds:[]},
      queue:[], excluded:[], current:null, items:[], live:[], steps:[]}')"
  printf 'state: budget %s items / %s min · review %s · may-close %s · max-decisions %s · max-review-rounds %s · base %s\n' \
    "$items" "$minutes" "$review" "$may_close" "$max_decisions" "$max_review_rounds" "${base:0:12}"
  printf 'state: bounds result %s · context warn %s · context max %s · worker prompt %s\n' \
    "$tool_result_max" "$context_warn" "$context_max" "$worker_prompt_max"
  printf 'state: deadline %s\n' "$(iso_utc "$deadline")"
}

cmd_get() {
  require_state
  [ $# -gt 0 ] || loop_die "get: usage: state.sh get <path>"
  # A bare path is accepted (`get run.base`) and a jq path is passed through (`.run.base`), because the
  # callers are shell scripts and quoting a leading dot at every call site is a place to forget it.
  local path="$1"
  case "$path" in .*) ;; *) path=".$path" ;; esac
  jq -r "$path | if type == \"string\" then . else tojson end" "$STATE_FILE"
}

cmd_show() {
  require_state
  # A run that wrote this state and is not running any more is not a run that is going: the state names the
  # process that wrote it, and the liveness of that process is what tells the two apart.
  local gone_stop="" owner_pid
  owner_pid=$(jq -r '.run.ownerPid // 0' "$STATE_FILE" 2>/dev/null || printf 0)
  case "$owner_pid" in ''|*[!0-9]*) owner_pid=0 ;; esac
  if [ "$owner_pid" -gt 0 ] && [ -z "$(jq -r '.run.stop.reason // ""' "$STATE_FILE" 2>/dev/null)" ] \
     && ! kill -0 "$owner_pid" 2>/dev/null; then
    gone_stop="the run that wrote this state is gone — its process (pid $owner_pid) is not running and it recorded no reason"
  fi
  jq -r --arg gone "$gone_stop" "$(bound_class_jq)"'
    (.run) as $r
    | "agent-issue-loop — " + (if .current == null then "no item in progress"
                              else ("#\(.current.issue) \(.current.change) · phase \(.current.phase)"
                                + (if ((.current.boundary // null) != null and ((.current.boundary.id // "") != ""))
                                   then " · offered by reading \(.current.boundary.id) at \(.current.boundary.at // "-")"
                                   else "" end)) end),
      "budget   \($r.items) items / \($r.minutes) min · \($r.items - (.items | length)) left · deadline \($r.deadlineAt) · \((($r.deadlineEpoch - now) / 60 | floor)) min left\(if $r.deadlineEpoch <= now then " · EXPIRED" else "" end)",
      "flags    review \($r.review) · review rounds \($r.maxReviewRounds // "?") · may-close \($r.mayClose) · max-decisions \($r.maxDecisions) · base \($r.base)",
      "bounds   result bound \($r.toolResultMaxChars // "?") · context warn \($r.itemContextWarn // "?") · context max \($r.itemContextMax // "?") · worker prompt \($r.workerPromptMaxBytes // "?")",
      "stop     \($r.stop.reason // (if $gone != "" then $gone else "not stopped — the run is still going, or it ended without recording a reason" end))",
      # The closures this run adopted rather than worked (issue #1065): the state records the fact
      # (`adopted`, written by `done --adopted yes`) and this line says it, so a run that spent nothing on
      # half its closures does not print the same shape as one that spent on all of them. Nothing is derived
      # from the spend: an authored closure under a provider that streams no usage carries the same `-`.
      "progress closed \(.items | map(select(.result == "done")) | length) · mis-diagnosed \(.items | map(select(.result == "falsified")) | length) · skipped \(.items | map(select(.result == "skipped")) | length) · blocked \(.items | map(select(.result == "blocked")) | length) · cut \(.items | map(select(.result == "cut")) | length) · of which adopted \(.items | map(select(.result == "done" and .adopted == true)) | length) · tokens per landed item \([.items[] | (.metrics.tokens // null) | select(. != null) | ((.input // 0) + (.output // 0) + (.cacheRead // 0) + (.cacheWrite // 0))] as $t | (.items | map(select(.result == "done")) | length) as $c | if $c == 0 or ($t | length) == 0 then "-" else ((($t | add) / $c / 1000000 * 10 | round) / 10 | "\(.) Mtok") end) of \($r.items)",
      "queue    \(.queue | length): \([.queue[].issue] | join(" "))",
      (if (($r.holds // []) | length) > 0 then "paused   \(((($r.holds | map(.seconds) | add) / 60) | floor)) min in \(($r.holds | length)) wait(s) — a pause moves the deadline, so it is not spent budget" else empty end),
      "excluded \(.excluded | length): \([.excluded[] | "#\(.issue) \(.reason)"] | join(" · "))",
      "",
      "items",
      (if (.items | length) == 0 then "  (none yet)"
       else (.items[] | (stop_class) as $c | (bound_of) as $b
         | (if (.metrics.roundBound // null) == null then (bound_round) else null end) as $rb
         | "  #\(.issue) \(.result)/\(.verdict) \(.change // "-") · \(.metrics.wallSeconds // "-")s · rounds \(.metrics.reviewRounds // "-") · gate \(.metrics.gate // "-")"
           + (if $c == "" then "" else " · stop " + $c end)
           + (if $b == null then "" else " \($b.boundKey)=\($b.boundValue)" end)
           + (if (.metrics.roundBound // null) == null then ""
              else " · round \(.metrics.roundBound.round // "-") ended at \(.metrics.roundBound.key)=\(.metrics.roundBound.value)" end)
           + (if $rb == null then "" else " · round ended at \($rb.boundKey)=\($rb.boundValue)" end) ) end)
  ' "$STATE_FILE"
}

cmd_set_base() {
  require_state
  [ $# -gt 0 ] || loop_die "set-base: usage: state.sh set-base <commit>"
  local sha="$1" branch
  [ -n "$sha" ] || loop_die "set-base: the commit is empty"
  git -C "$LOOP_ROOT" rev-parse --verify --quiet "$sha^{commit}" >/dev/null ||
    loop_die "set-base: $sha is not a commit"
  branch=$(loop_base_ref)
  git -C "$LOOP_ROOT" rev-parse --verify --quiet "$branch^{commit}" >/dev/null ||
    loop_refuse "set-base: there is no base branch $branch to advance — the base every closure is recorded against has to be a branch this repository has"
  git -C "$LOOP_ROOT" merge-base --is-ancestor "$sha" "$branch" 2>/dev/null ||
    loop_refuse "set-base: $sha is not on $branch — recording it would close items against a base that never carried their fix"
  patch_state '.run.base = $sha' --arg sha "$sha"
  printf 'state: base advanced to %s\n' "${sha:0:12}"
}

# The measurement's output is the record's source: a step is entered by its `LOOP-BASERED-STEP:<command>|<n>` line, and a
# step that failed without naming a case carries the line it failed on as `LOOP-BASERED-LINE:<command>|<line>` — the
# only pair two unnamed reds can be compared by (issue #1391). One reader, so a change to the shape is one change and not
# two that must agree — and the two writers below, the whole set and one step of it, read it through this one function.
base_red_read() { # <file> → `{cases: {step: [case names]}, lines: {step: <the line it failed on>}}`
  jq -Rn '
    reduce inputs as $line ({cases: {}, lines: {}};
      if ($line | test("^LOOP-BASERED-STEP:")) then
        ($line | capture("^LOOP-BASERED-STEP:(?<step>.*)\\|[0-9]+$") | .step) as $s
        | .cases[$s] = [] | .lines |= del(.[$s])
      elif ($line | test("^LOOP-BASERED-CASE:")) then
        ($line | capture("^LOOP-BASERED-CASE:(?<step>.*)\\|(?<case>.+)$")) as $c
        | .cases[$c.step] += [$c.case]
      elif ($line | test("^LOOP-BASERED-LINE:")) then
        ($line | capture("^LOOP-BASERED-LINE:(?<step>.+?)\\|(?<line>.*)$")) as $l
        | .lines[$l.step] = $l.line
      else . end)
  ' < "$1"
}

cmd_base_red() { # the red the run's base already carried, from the measurement's own output (issue #921)
  require_state
  local from="" base="" red
  while [ $# -gt 0 ]; do
    case "$1" in
      --from) need_value "$@"; from="${2:-}"; shift 2 ;;
      --base) need_value "$@"; base="${2:-}"; shift 2 ;;
      *) loop_die "base-red: unknown argument $1" ;;
    esac
  done
  [ -n "$from" ] || loop_die "base-red: usage: state.sh base-red --from <the pre-flight's output> [--base <sha>]"
  [ -r "$from" ] || loop_die "base-red: cannot read $from"
  red=$(base_red_read "$from") || loop_die "base-red: cannot read the pre-flight's output at $from"
  printf '%s' "$red" | jq -e '.cases | type == "object"' >/dev/null 2>&1 ||
    loop_die "base-red: $from is not a pre-flight's output"
  patch_state '.run.baseRed = $red.cases | .run.baseRedLine = $red.lines | .run.baseRedBase = $base' \
    --argjson red "$red" --arg base "$base"
  printf 'state: base red recorded — %s step(s) already red at %s\n' \
    "$(printf '%s' "$red" | jq -r '.cases | length')" "${base:0:12}"
}

# One step's base state, as the gate that first needed it measured it (issue #944). The run no longer takes a pre-flight
# over the whole profile before it works anything: 1 251 of the 1 772 s a measured base-red cost were steps no item of
# the night would consult, and the run paid them before its first item. So a gate measures the one step it has just
# found red, on the same base tree the pre-flight measured in, and records it here — merged into the record the run
# already holds, so a second item's gate reads what the first one measured. A step the base is **green** at names no
# line here and records nothing: absence is what "the base carried no red at this step" already means to the gate,
# and a record written from a call that measured nothing is the one thing this must never produce.
# The attempt a gate makes **before** it measures (issue #1290). The record `base-red-step` writes is an
# *answer*, and a measurement that overruns its bound or is ended with the round gives none — so the run paid the
# suite and held no note of it, and the next round of the same run paid the same 25-40 minutes again. This is the
# note: the step and the base, written before the child starts, read by the gate that would measure it next.
cmd_roll_comment() { # <issue> [--id <comment-id>] → the comment id, or nothing when the item has none
  # The id of the one comment an item's rolling state is kept in (issue #1182). One comment per item, edited at every
  # transition, so six transitions are one record and not six: the run writes the id here the first time it posts that
  # comment and reads it back here on every later transition. A run that has not posted one for this item yet prints
  # nothing, which is the same answer as an item with no comment and is what the writer turns into a first post.
  require_state
  local issue="${1:-}" id=""
  case "$issue" in
    ''|*[!0-9]*) loop_die "roll-comment: usage: state.sh roll-comment <issue> [--id <comment-id>]" ;;
  esac
  shift
  while [ $# -gt 0 ]; do
    case "$1" in
      --id) need_value "$@"; id="${2:-}"; shift 2 ;;
      *) loop_die "roll-comment: unknown argument $1" ;;
    esac
  done
  if [ -n "$id" ]; then
    case "$id" in
      *[!0-9]*) loop_die "roll-comment: --id takes a comment id, not '$id'" ;;
    esac
    patch_state '.run.rollComment = ((.run.rollComment // {}) + {($issue): ($id | tonumber)})' \
      --arg issue "$issue" --arg id "$id" >/dev/null
    return 0
  fi
  jq -r --arg issue "$issue" '(.run.rollComment // {})[$issue] // empty' "$STATE_FILE" 2>/dev/null
}

cmd_base_red_attempt() { # --step <command> --base <sha>
  require_state
  local base="" step=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --base) need_value "$@"; base="${2:-}"; shift 2 ;;
      --step) need_value "$@"; step="${2:-}"; shift 2 ;;
      *) loop_die "base-red-attempt: unknown argument $1" ;;
    esac
  done
  [ -n "$base" ] || loop_die "base-red-attempt: usage: state.sh base-red-attempt --step <command> --base <sha>"
  [ -n "$step" ] || loop_die "base-red-attempt: usage: state.sh base-red-attempt --step <command> --base <sha>"
  patch_state '.run.baseRedTried = ((.run.baseRedTried // {}) + {($step): $base})' --arg step "$step" --arg base "$base"
  printf 'state: base state of %s attempted at %s — recorded, so this run does not pay for it twice\n' \
    "$step" "${base:0:12}"
}

cmd_base_red_step() { # <the measurement's output> → the record, one step wider (issue #944)
  require_state
  local from="" base="" step="" red others
  while [ $# -gt 0 ]; do
    case "$1" in
      --from) need_value "$@"; from="${2:-}"; shift 2 ;;
      --base) need_value "$@"; base="${2:-}"; shift 2 ;;
      --step) need_value "$@"; step="${2:-}"; shift 2 ;;
      *) loop_die "base-red-step: unknown argument $1" ;;
    esac
  done
  [ -n "$from" ] || loop_die "base-red-step: usage: state.sh base-red-step --from <the measurement's output> [--base <sha>] [--step <command>]"
  [ -r "$from" ] || loop_die "base-red-step: cannot read $from"
  red=$(base_red_read "$from") || loop_die "base-red-step: cannot read the measurement's output at $from"
  printf '%s' "$red" | jq -e '.cases | type == "object"' >/dev/null 2>&1 ||
    loop_die "base-red-step: $from is not a gate's base-red output"
  # The step a caller names is the step the record gains: an output that names another command is a measurement of
  # something else, and merging it would date a red the gate never asked about to the base it did.
  if [ -n "$step" ]; then
    others=$(printf '%s' "$red" | jq -r --arg c "$step" '[.cases | keys[] | select(. != $c)] | join(", ")') || others=""
    [ -z "$others" ] ||
      loop_die "base-red-step: the output at $from names $others, and this call measures $step"
  fi
  patch_state '.run.baseRed = ((.run.baseRed // {}) + $red.cases) | .run.baseRedLine = ((.run.baseRedLine // {}) + $red.lines) | .run.baseRedBase = $base' \
    --argjson red "$red" --arg base "$base"
  printf 'state: base state of %s recorded — %s case(s) red at %s\n' \
    "${step:-the measured step}" \
    "$(printf '%s' "$red" | jq -r '.cases | [.[] | length] | add // 0')" "${base:0:12}"
}

cmd_base_red_used() { # what a gate subtracted because the base already had it (issue #921)
  require_state
  local steps='{}' step raised
  while [ $# -gt 0 ]; do
    case "$1" in
      --step) need_value "$@"; step="${2:-}"; shift 2 ;;
      *) loop_die "base-red-used: unknown argument $1" ;;
    esac
    [ $# -gt 0 ] && [ "$1" = --count ] || loop_die "base-red-used: every --step is followed by its --count <n>"
    need_value "$@"; raised="${2:-}"; shift 2
    case "$raised" in ''|*[!0-9]*) loop_die "base-red-used: --count must be a non-negative integer" ;; esac
    steps=$(printf '%s' "$steps" | jq -c --arg step "$step" --argjson n "$raised" '. + {($step): $n}') ||
      loop_die "base-red-used: cannot add $step to the record"
  done
  [ "$(printf '%s' "$steps" | jq -r 'length')" -gt 0 ] ||
    loop_die "base-red-used: nothing was subtracted — a call that names no step records nothing"
  patch_state '.run.baseRedUsed = {at: (now | todate), steps: $steps}' --argjson steps "$steps"
  printf 'state: %s step(s) recorded as carried by the base\n' "$(printf '%s' "$steps" | jq -r 'length')"
}

cmd_stop() { # the condition that ended the run, as `next` names it
  require_state
  [ $# -gt 0 ] || loop_die "stop: usage: state.sh stop <reason>"
  local reason="$1"
  [ -n "$reason" ] || loop_die "stop: a stop names the condition that ended the run"
  patch_state '.run.stop = {reason: $reason, at: (now | todate)}' --arg reason "$reason"
  printf 'state: stop recorded — %s\n' "$reason"
}

cmd_prescreen_failed() { # <status> — the item boundary's pre-screen could not be read; the queue stays as it is
  require_state
  [ $# -gt 0 ] || loop_die "prescreen-failed: usage: state.sh prescreen-failed <status>"
  local status="$1"
  case "$status" in ''|*[!0-9]*) loop_die "prescreen-failed: the status must be a non-negative integer" ;; esac
  # Deliberately patches only `.run.prescreen`: a reading that failed never replaces `.queue`, because an outage that
  # read as an empty queue would end the run politely and wrongly (issue #1472).
  patch_state '.run.prescreen = {failed: true, status: $status, at: (now | todate)}' --argjson status "$status"
  printf 'state: the pre-screen at the item boundary failed (exit %s) — the queue is kept\n' "$status"
}

# The wait a condition outside the run imposed, which `run.sh` sleeps through before it asks `next` again. The
# deadline moves with it, because the budget is what the run may *spend* and a pause spends nothing: without this
# a run whose provider resets in six hours would end at its own deadline while asleep and never resume. The wait is
# recorded as well, so a run that took nine hours to work three items can say how much of that was a pause — which
# is the reading the item's own wall times cannot give (they start and end inside a child, never over a hold).
cmd_hold() { # <seconds> [--reason TEXT]
  require_state
  local seconds="" reason="a condition outside the run"
  while [ $# -gt 0 ]; do
    case "$1" in
      --seconds) need_value "$@"; seconds="${2:-}"; shift 2 ;;
      --reason) need_value "$@"; reason="${2:-}"; shift 2 ;;
      *) loop_die "hold: unknown argument $1" ;;
    esac
  done
  case "$seconds" in ''|*[!0-9]*|0) loop_die "hold: --seconds must be a positive integer" ;; esac
  patch_state '.run.deadlineEpoch += $seconds
               | .run.deadlineAt = (.run.deadlineEpoch | todate)
               | .run.holds = ((.run.holds // []) + [{at: (now | todate), seconds: $seconds, reason: $reason}])' \
    --argjson seconds "$seconds" --arg reason "$reason"
  printf 'state: paused %ss — the deadline is now %s\n' "$seconds" "$(jq -r '.run.deadlineAt' "$STATE_FILE")"
}

cmd_score_landings() {
  require_state
  local issue sha runs verdict reddened
  while IFS=$'\t' read -r issue sha; do
    [ -n "$issue" ] || continue
    if ! command -v gh >/dev/null 2>&1; then
      printf 'landing #%s %s: unscored — there is no gh on PATH to read the pipeline it caused\n' "$issue" "$sha"
      continue
    fi
    if ! runs=$(gh run list --commit "$sha" --limit 20 \
        --json databaseId,headSha,event,status,conclusion 2>/dev/null); then
      printf 'landing #%s %s: unscored — the pipeline runs of this commit could not be read\n' "$issue" "$sha"
      continue
    fi
    verdict=$(printf '%s' "$runs" | jq -r --arg sha "$sha" '
      [ .[] | select((.headSha // "") == $sha) | select((.event // "push") == "push") ] as $push
      | if ($push | length) == 0 then "none"
        elif ([$push[] | select((.status // "") == "completed")] | length) == 0 then "running"
        else (([$push[] | select((.status // "") == "completed")] | .[0].conclusion) // "")
        end' 2>/dev/null) || verdict="unreadable"
    case "$verdict" in
      none)
        printf 'landing #%s %s: unscored — no push run names this commit yet\n' "$issue" "$sha"
        continue ;;
      running)
        printf 'landing #%s %s: unscored — the push run of this commit has not finished\n' "$issue" "$sha"
        continue ;;
      unreadable|"")
        printf 'landing #%s %s: unscored — the pipeline runs of this commit could not be read\n' "$issue" "$sha"
        continue ;;
    esac
    # A run that ended in one of these three did not break the base; every other conclusion is a red pipeline (the
    # vocabulary `broken-main` files on: failure, cancelled, timed_out, startup_failure, error).
    case "$verdict" in
      success|skipped|neutral) reddened=false ;;
      *) reddened=true ;;
    esac
    patch_state '.items = [ .items[]
        | if .issue == $i and ((.merged.sha // "") != "") and .landedReddenedMain == null
          then .landedReddenedMain = $v else . end ]' \
      --argjson i "$issue" --argjson v "$reddened"
    if [ "$reddened" = true ]; then
      printf 'landing #%s %s: reddened main — its push run ended %s\n' "$issue" "$sha" "$verdict"
    else
      printf 'landing #%s %s: did not redden main — its push run ended %s\n' "$issue" "$sha" "$verdict"
    fi
  done < <(jq -r '.items[]
    | select((.merged.sha // "") != "") | select(.landedReddenedMain == null)
    | [(.issue | tostring), .merged.sha] | @tsv' "$STATE_FILE")
}

cmd_lock() {
  state_resolve
  local owner="${PPID:-unknown}"
  while [ $# -gt 0 ]; do
    case "$1" in
      --owner) need_value "$@"; owner="${2:-}"; shift 2 ;;
      *) loop_die "lock: unknown argument $1" ;;
    esac
  done
  mkdir -p "$STATE_DIR"
  if ! mkdir "$LOCK_FILE" 2>/dev/null; then
    # The lock is a lease, not a tombstone. A run that was killed with a signal no trap can catch leaves its
    # lock behind, and a lock whose owner is not running any more must not refuse every run that follows it:
    # the run takes it over and says so (measured 2026-10-22: the run killed at 19:19 left the lock, and the
    # run that started at 19:34 was refused by it two minutes into a 240-minute budget — after having replaced
    # the live run's state and merged its item). A live owner is the refusal it has always been.
    local holder holder_pid
    holder=$(cat "$LOCK_FILE/owner" 2>/dev/null || printf 'an unknown process')
    holder_pid=$(printf '%s' "$holder" | tr -cd '0-9')
    if [ -n "$holder_pid" ] && kill -0 "$holder_pid" 2>/dev/null; then
      loop_note "another run holds $LOCK_FILE (owner $holder) — one run per slot"
      exit "$LOOP_REFUSE"
    fi
    rm -rf "$LOCK_FILE" 2>/dev/null || true
    mkdir "$LOCK_FILE" 2>/dev/null || { loop_note "another run holds $LOCK_FILE — one run per slot"; exit "$LOOP_REFUSE"; }
    printf 'took over the lock %s: its owner %s is not running any more\n' "$LOCK_FILE" "$holder" >&2
  fi
  printf '%s\n' "$owner" > "$LOCK_FILE/owner"
  printf 'lock held: %s (owner %s)\n' "$LOCK_FILE" "$owner"
}

cmd_unlock() {
  state_resolve
  local owner="${PPID:-unknown}"
  while [ $# -gt 0 ]; do
    case "$1" in
      --owner) need_value "$@"; owner="${2:-}"; shift 2 ;;
      *) loop_die "unlock: unknown argument $1" ;;
    esac
  done
  [ -d "$LOCK_FILE" ] || return 0
  # Only the holder releases it, so a lock left behind by a killed process is reported by the next
  # run's attempt rather than being silently stolen.
  local holder
  holder=$(cat "$LOCK_FILE/owner" 2>/dev/null || printf '')
  if [ -n "$holder" ] && [ "$holder" != "$owner" ]; then
    loop_note "not releasing $LOCK_FILE — it is held by $holder"
    return 0
  fi
  rm -rf "$LOCK_FILE"
}

# `--slot <n>` names which slot's run this call is about (issue #1402), and it is read here, once, before the
# state is resolved, so every command takes it without its own parser growing a case for it — the same idiom
