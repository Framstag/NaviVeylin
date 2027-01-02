#!/usr/bin/env bash
# state-queue.sh — the queue's verbs (issue #1503), sourced by the entry: what may start, what is next, and what a
# tick answers.
#
# `next` is the budget's reading (exit 3 when the run may not continue, 6 to wait); `tick` is the one the entry asks,
# because it also weighs the work in flight and the items a person moved. `queue` is the pre-screen's write and
# `projection` is the item state a label is derived from. They are one family because they answer one question — which
# item, and may anything start — over one record.
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/loop/lib.sh
source "$here/lib.sh"
# shellcheck source=tools/loop/state-common.sh
source "$here/state-common.sh"
cmd_projection() { # <issue> [--in-flight yes|no] [--awaiting none|decision|device]
  local issue="" in_flight="" awaiting=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --in-flight) need_value "$@"; in_flight="${2:-}"; shift 2 ;;
      --awaiting) need_value "$@"; awaiting="${2:-}"; shift 2 ;;
      -*) loop_die "projection: unknown argument $1" ;;
      *) [ -z "$issue" ] || loop_die "projection: one issue per call"; issue="$1"; shift ;;
    esac
  done
  case "$issue" in
    ''|*[!0-9]*) loop_die "projection: usage: state.sh projection <issue> [--in-flight yes|no] [--awaiting none|decision|device]" ;;
  esac
  case "$in_flight" in ''|yes|no) ;; *) loop_die "projection: --in-flight must be yes or no" ;; esac
  case "$awaiting" in ''|none|decision|device) ;; *) loop_die "projection: --awaiting must be none, decision or device" ;; esac
  require_state
  [ -n "$in_flight" ] || in_flight=$(jq -r --arg i "$issue" '.projection[$i].inFlight // "no"' "$STATE_FILE")
  [ -n "$awaiting" ] || awaiting=$(jq -r --arg i "$issue" '.projection[$i].awaiting // "none"' "$STATE_FILE")
  patch_state '.projection = ((.projection // {}) + {($issue): {inFlight: $inFlight, awaiting: $awaiting, at: $at}})' \
    --arg issue "$issue" --arg inFlight "$in_flight" --arg awaiting "$awaiting" \
    --arg at "$(iso_utc "$(now_epoch)")"
  printf 'projection #%s in-flight=%s awaiting=%s\n' "$issue" "$in_flight" "$awaiting"
}

cmd_next() {
  cmd_next_head "$@"
}

# The open pull requests the forge holds, as a count (`LOOP_OPEN_PRS_CMD`). A count that cannot be read is **zero** and
# a note, never a refusal: the bound is a courtesy to the forge, and a reader that is missing on this host must not
# end a run that could work (the same reading the quota check makes, `cmd_next`).
loop_open_prs() {
  local cmd out
  cmd=$(loop_conf_value LOOP_OPEN_PRS_CMD)
  [ -n "$cmd" ] || { printf '0\n'; return 0; }
  out=$($cmd < /dev/null 2>/dev/null) || {
    loop_note "state: the open pull-request count '$cmd' could not be read — the bound is not applied"
    printf '0\n'
    return 0
  }
  case "$out" in
    ''|*[!0-9]*) loop_note "state: the open pull-request count '$cmd' answered '$out' — the bound is not applied"; out=0 ;;
  esac
  printf '%s\n' "$out"
}

# The tick: which item the run starts next (issue #1172). The budget's five conditions answer whether the run may
# start **another** item at all, and they are asked first and unchanged (`cmd_next_head`) — an item that may not
# start is stopped for the reason the budget gives, with the tick's two readings never consulted. What this verb adds
# is the item: `.queue` is an order, and its head is next only when it is ready.
#
# The two figures are the caller's where it has them: `--in-flight-max` defaults to the profile's
# `LOOP_MAX_IN_FLIGHT` and `--open-prs` to what `loop_open_prs` reads, and a case that owns neither passes both.
cmd_tick() {
  require_state
  local in_flight_max="" open_prs="" moved="" answer reason head
  while [ $# -gt 0 ]; do
    case "$1" in
      --in-flight-max) need_value "$@"; in_flight_max="${2:-}"; shift 2 ;;
      --open-prs) need_value "$@"; open_prs="${2:-}"; shift 2 ;;
      # What the poll reported as moved (issue #1344), or the empty word when nothing moved: the core reads a
      # comma-separated list and an empty one is a set with nothing in it.
      --moved) need_value "$@"; moved="${2:-}"; shift 2 ;;
      *) loop_die "tick: unknown argument $1" ;;
    esac
  done
  case "$in_flight_max" in ''|*[!0-9]*) in_flight_max=$(loop_conf_value LOOP_MAX_IN_FLIGHT) ;; esac
  case "$open_prs" in ''|*[!0-9]*) open_prs=$(loop_open_prs) ;; esac
  # The budget first, and its sentence is the run's own: `cmd_next_head` exits 3 (or 6) itself, and that exit is
  # this verb's, because a run that may not start an item may not start a ready one either. Its sentence is caught
  # here rather than discarded, so the caller reads the reason `next` would have printed.
  head=$(cmd_next_head) || {
    local st=$?
    [ -z "$head" ] || printf '%s\n' "$head"
    exit "$st"
  }
  answer=$(loop_core tick --state "$STATE_FILE" --in-flight-max "$in_flight_max" --open-prs "$open_prs" \
    --moved="$moved") || loop_die "tick: the core could not answer which item is next"
  reason=$(printf '%s' "$answer" | jq -r '.reason // ""')
  if [ -n "$reason" ]; then
    printf '%s\n' "$reason"
    exit "$LOOP_STOP"
  fi
  printf '%s' "$answer" | jq -r '.item'
}

cmd_next_head() {
  require_state
  local decision reason
  # The five conditions are the core's answer, not this file's arithmetic (issues #908, #1120). They used to live in
  # one `jq` filter for four of them and in a second filter plus shell arithmetic for the fifth, which meant a run's
  # stop rule had two homes: the sentences here and the figures there. `loop_core budget` answers all five in one JVM
  # start (design D2), in this file's own order and this file's own words, so the protocol has one home.
  #
  # The streak counts **refusals**, never cuts and never a block the run's own bound caused (issues #785, #786, #790):
  # a phase the run's bound ended is one the next run resumes, so an item recorded `cut` is no more a stop than one
  # that closed — and the mechanism is read beside the result too, because a state a tree wrote before `cut` carried a
  # bound still says `blocked` with `stopReason: bound` for the same fact. The item's verdict is read beside both,
  # because an item the tracker did not answer for is `blocked` with the verdict `unreadable` and starts no child at
  # all — it reached no gate, no provider and no tree, so it spends no place in the streak either (issue #982).
  # Measured 2026-11-05: five of six runs
  # stopped on this streak, 758 of 3211 budgeted minutes used across them, and six of that day's eight blocks were
  # bound cuts (issue #786). The count is the recorded one (`LOOP_REFUSAL_STREAK_STOP`, issue #804).
  #
  # The floor follows the **cheapest** item the run has finished, times the spread the measurements show (1.5),
  # rounded up to the whole minute: that is what admits a tail of 10-15 min skips after a history that also holds a
  # 60-minute change, where a median would let that one expensive item refuse the tail (issues #206, #674, design D5).
  decision=$(loop_core budget --state "$STATE_FILE" --streak "$STREAK_STOP" --floor-minutes "$FLOOR_MINUTES") \
    || loop_die "next: the core could not answer the budget decision"
  reason=$(printf '%s' "$decision" | jq -r '.reason // ""')
  if [ -z "$reason" ]; then
    # The last condition is outside the run: the provider's own balance, read through the project's
    # `LOOP_QUOTA_CMD` (empty for a project with no such reading — the check does not exist and nothing changes).
    # The command is this project's, the question is the engine's: the run owns *when* it is asked (a boundary
    # between two items) and the reader owns how it is answered (`tools/loop-quota.sh`). Exit 3 from the reader is
    # the hold this function passes on as its own exit 6, with the reader's lines — the reason and the instant it
    # names — kept verbatim; any other non-zero status is a check that could not be made and is **not** a refusal
    # (the rule the floor above and the run's host reading already follow), so the run proceeds and the failure is
    # named on stderr rather than ending a budget.
    local quota_cmd quota_out quota_status
    quota_cmd=$(loop_conf_value LOOP_QUOTA_CMD)
    if [ -n "$quota_cmd" ]; then
      quota_status=0
      quota_out=$( cd "$LOOP_ROOT" &&
        LOOP_QUOTA_SESSION_MIN_PERCENT="$(loop_conf_value LOOP_QUOTA_SESSION_MIN_PERCENT)" \
        LOOP_QUOTA_WEEKLY_MIN_PERCENT="$(loop_conf_value LOOP_QUOTA_WEEKLY_MIN_PERCENT)" \
        LOOP_QUOTA_PACING_RESERVE_PERCENT="$(loop_conf_value LOOP_QUOTA_PACING_RESERVE_PERCENT)" \
        LOOP_QUOTA_PACING="$(loop_conf_value LOOP_QUOTA_PACING)" \
        LOOP_QUOTA_FINAL_WINDOW_HOURS="$(loop_conf_value LOOP_QUOTA_FINAL_WINDOW_HOURS)" \
        LOOP_QUOTA_FINAL_MIN_PERCENT="$(loop_conf_value LOOP_QUOTA_FINAL_MIN_PERCENT)" \
        $quota_cmd < /dev/null 2>/dev/null ) || quota_status=$?
      case "$quota_status" in
        0)
          # A reader that exits 0 may still have something to say: it does exactly when the balance could not be
          # read, which is the one case in which the run should know it is burning quota blind.
          [ -z "$quota_out" ] || loop_note "state: $quota_out"
          ;;
        "$LOOP_HOLD_READ")
          printf '%s\n' "$quota_out"
          exit "$LOOP_HOLD"
          ;;
        *)
          loop_note "state: the quota check '$quota_cmd' exited $quota_status — a check that cannot be made is not a refusal"
          ;;
      esac
    fi
  fi
  if [ -n "$reason" ]; then
    printf '%s\n' "$reason"
    exit "$LOOP_STOP"
  fi
  printf '%s\n' "$decision" | jq -r '.item'
}

cmd_queue() {
  require_state
  local json boundary_id="" read_at=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --boundary-id) need_value "$@"; boundary_id="${2:-}"; shift 2 ;;
      --read-at) need_value "$@"; read_at="${2:-}"; shift 2 ;;
      *) loop_die "queue: unknown argument $1" ;;
    esac
  done
  json=$(cat)
  printf '%s' "$json" | jq -e 'type == "array"' >/dev/null 2>&1 \
    || loop_die "queue: the queue must be a JSON array"
  # The queue, the exclusions and the per-item records arrive together: the pre-screen that produced
  # them is the run's own output, and an exclusion reported only to a console would be lost (D6).
  local queue excluded kept
  # What an exclusion of this run already carries, so a second pre-screen does not erase the run's own record.
  kept=$(jq -c '[.excluded[] | select(has("mechanism")) | {issue, mechanism, adoptionRefusal, branch, paths}]' "$STATE_FILE" 2>/dev/null || printf '[]')
  # The epic an item belongs to is written beside its class and never read back from the tracker (issue #920): the
  # report groups a run's items by it, and the report reads the state alone. `parent` is the screen's own field, so a
  # record written before it existed, or a tracker whose items carry no parent, keeps `null` here.
  queue=$(printf '%s' "$json" | jq -c --arg queued "$(loop_role queuedVerdict)" '[.[] | select((.verdict // $queued) == $queued) | {issue, class, category, verdict, reason, rank, gates, pinned, parent, rework}]')
  # The exclusion carries the one clause of evidence that produced it (the branch a previous attempt left
  # behind, or the label that states why): the run escalates the decisions among the exclusions, and it cannot
  # cite evidence it threw away here. What the run itself decided about an exclusion before a re-screen arrives
  # — the mechanism `unmergeable` and the adoption's own refusal (issue #794) — is carried over: the pre-screen
  # reads the tracker and git again, and a branch it excluded twice is the same branch, so the run must not
  # escalate on its second reading what it recorded as work on its first.
  excluded=$(printf '%s' "$json" | jq -c --arg queued "$(loop_role queuedVerdict)" --argjson kept "${kept:-[]}" '[
    .[] | select((.verdict // $queued) != $queued)
    | . as $r
    | {issue, class, verdict, reason, evidence, alreadyEscalated: (.alreadyEscalated // false), parent}
    | . as $e | ($kept | map(select(.issue == $e.issue)) | .[0] // {}) as $d
    | $e + (if ($d | has("mechanism")) then {mechanism: $d.mechanism, adoptionRefusal: ($d.adoptionRefusal // ""), branch: ($d.branch // null), paths: ($d.paths // null)} else {} end)
    | (if ($r.request // null) != null then . + {request: $r.request} else . end)]')
  # The reading's own boundary (issue #1488): one identifier and the moment it read, so a start can record which
  # pre-screen pass offered its item after a later pass replaces the queue. A caller that names neither gets the
  # write's own timestamp and process as its boundary.
  [ -n "$boundary_id" ] || boundary_id="prescreen-$(now_epoch)-$$"
  [ -n "$read_at" ] || read_at=$(iso_utc "$(now_epoch)")
  # An item this run has already recorded, or holds in flight, is never queued again: the pre-screen reads the
  # tracker, and a second pass over the same tracker would hand back the item the run has just finished with, or
  # the one a boundary re-read has just offered again while its child was still working it (issue #1511). An item
  # the run holds in flight is a `.live[]` row whose `lock` is still held — `.items` does not carry it yet, so the
  # `.items` exclusion alone put it back in the queue.
  patch_state '
    (([(.items // [])[] | .issue] + [(.live // [])[] | select(.lock != null) | .issue]) | unique) as $handled
    | .queue = ($q | map(select(.issue as $i | ($handled | index($i)) | not)))
    | .excluded = $e
    | .run.prescreen = {id: $id, at: $at}' --argjson q "$queue" --argjson e "$excluded" \
    --arg id "$boundary_id" --arg at "$read_at"
  # One line per candidate this write refused because the run holds it in flight (issue #1511): the pre-screen
  # discards the verb's stdout, so the record survives only on stderr.
  refused_issues=$(jq -r --argjson q "$queue" '
    ([(.items // [])[] | .issue] | unique) as $handled
    | ([(.live // [])[] | select(.lock != null) | .issue]) as $held
    | $q[] | .issue as $i
    | select((($held | index($i)) != null) and (($handled | index($i)) == null))
    | .issue' "$STATE_FILE" 2>/dev/null || true)
  if [ -n "$refused_issues" ]; then
    printf '%s\n' "$refused_issues" | while IFS= read -r refused; do
      [ -n "$refused" ] || continue
      loop_note "queue: refused #$refused — the run holds it in flight"
    done
  fi
  printf 'queue: %s candidate(s), %s excluded\n' \
    "$(jq -r '.queue | length' "$STATE_FILE")" "$(jq -r '.excluded | length' "$STATE_FILE")"
}

