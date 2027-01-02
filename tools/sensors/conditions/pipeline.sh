#!/usr/bin/env bash
# pipeline.sh — the conditions the change pipeline creates (issue #1179): how many requests stand open, how old
# the oldest is, and how often the checks come back red.
#
# One script, three rows: the registry names the row, passes its threshold and its consecutive count in
# `SENSORS_ID`, `SENSORS_THRESHOLD` and `SENSORS_CONSECUTIVE`, and the `case` below is the whole of the
# difference between the three. That is the shape `doc-context.sh` already has, and it keeps one reading of the
# forge beside all three conditions that read it.
#
# Every row answers in the registry's three outcomes: a violation carries the number it measured, a clear verdict
# carries the same number, and a forge that cannot be read is `sensors_emit_error` — a record line, never a
# silent pass (a row that prints nothing reads as a failed check).
#
# Inputs (set by `run.sh`): SENSORS_ID, SENSORS_THRESHOLD, SENSORS_NOW, SENSORS_CONDITIONS.
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/sensors/lib.sh
source "$here/../lib.sh"

threshold="${SENSORS_THRESHOLD:-}"
case "$threshold" in ''|*[!0-9.]*) sensors_emit_error '{"row":"unknown"}' "no-numeric-threshold"; exit 0 ;; esac

# Hours are the unit the age row is declared in, and the clock is the runner's: `SENSORS_NOW` is passed in so a
# recorded run replays the same ages it recorded instead of aging as it is re-read.
now="${SENSORS_NOW:-}"
case "$now" in ''|*[!0-9]*) now=$(date +%s) ;; esac

# The age of an ISO-8601 timestamp in hours, against the runner's clock: one `date` and one `awk`, so a test can
# pass its own `SENSORS_NOW` and read the same number twice.
age_hours() { # <created-at> <now-epoch> → hours with one decimal
  local created="$1" now="$2" epoch
  epoch=$(date -d "$created" +%s 2>/dev/null) || epoch=0
  [ "${epoch:-0}" -gt 0 ] || { printf '0'; return 0; }
  # A timestamp the runner's clock has not reached yet is an age of zero: a clock skew is not a violation, and a
  # negative number would read as one in a row whose comparison is `greater-than`.
  awk -v n="$now" -v e="$epoch" 'BEGIN{printf "%.1f", (n > e) ? (n - e) / 3600 : 0}'
}

emit_clear_or_violation() { # <fields> <identity-key> <measurement> <over:yes|no> <title> <claim>
  local fields="$1" key="$2" measurement="$3" over="$4" title="$5" claim="$6" fingerprint verdict
  fingerprint=$(sensors_fingerprint "$fields" "$key")
  if [ "$over" = "yes" ]; then verdict=violation; else verdict=clear; fi
  # The bound the reading compared travels with the finding: a row whose bound is declared elsewhere (as this one's
  # is, issue #1629) still has the item it files name the number it measured against.
  sensors_emit "$fingerprint" "$measurement" "$verdict" "$fields" "" "$title" "$claim" "$threshold"
}

case "$SENSORS_ID" in
  # How many requests the pipeline holds at once. The identity is the row's own, so the finding lands on no issue
  # and closes nothing: it is a reading of the forge, and a person decides what to close.
  pr-open-count)
    if ! prs=$(gh pr list --limit 200 --json number 2>/dev/null); then
      sensors_emit_error '{"scope":"pipeline"}' "no-pull-request-list"
      exit 0
    fi
    count=$(jq -r 'if type == "array" then length else empty end' <<< "$prs" 2>/dev/null)
    if [ -z "$count" ]; then
      sensors_emit_error '{"scope":"pipeline"}' "unreadable-pull-request-list"
      exit 0
    fi
    over=no; awk -v c="$count" -v t="$threshold" 'BEGIN{exit !(c > t)}' && over=yes
    emit_clear_or_violation '{"scope":"pipeline"}' "scope" "$count" "$over" \
      "the change pipeline holds more requests than its bound" \
      "$count pull request(s) stand open, against a bound of $threshold"
    ;;

  # How long the oldest open request has waited. One reading per request, so the finding names which one a person
  # should look at — and a request that is younger than the bound reads clear rather than silent.
  pr-age)
    if ! prs=$(gh pr list --limit 200 --json number,createdAt 2>/dev/null); then
      sensors_emit_error '{"pr":"unknown"}' "no-pull-request-list"
      exit 0
    fi
    rows=$(jq -r 'if type == "array" then (.[]? | [.number, (.createdAt // "")] | @tsv) else empty end' <<< "$prs" \
      2>/dev/null)
    if [ -z "$rows" ]; then
      # An empty pipeline is a clear reading of this row, not an unreadable one: `gh` answered and holds nothing.
      emit_clear_or_violation '{"pr":"none"}' "pr" 0 no \
        "no change request is older than its bound" "the pipeline holds no open pull request"
      exit 0
    fi
    while IFS=$'\t' read -r number created; do
      [ -n "$number" ] || continue
      age=$(age_hours "$created" "$now")
      case "$age" in ''|*[!0-9.]*) age=0 ;; esac
      over=no; awk -v a="$age" -v t="$threshold" 'BEGIN{exit !(a > t)}' && over=yes
      fields=$(jq -nc --arg pr "$number" '{pr: $pr}')
      emit_clear_or_violation "$fields" "pr" "$age" "$over" \
        "a change request is older than its bound" \
        "pull request #${number} has waited ${age} h, against a bound of ${threshold} h"
    done <<< "$rows"
    ;;

  # How often the checks come back red, as a percentage over the last recorded window. One reading for the whole
  # pipeline: a red rate is a property of the pipeline and not of one run, and the consecutive count the registry
  # carries is what keeps one bad afternoon from filing anything.
  ci-red-rate)
    window="${SENSORS_WINDOW:-20}"
    case "$window" in ''|*[!0-9]*) window=20 ;; esac
    if ! runs=$(gh run list --limit "$window" --json conclusion 2>/dev/null); then
      sensors_emit_error '{"scope":"pipeline"}' "no-run-list"
      exit 0
    fi
    read -r red total <<< "$(jq -r 'if type == "array" then
        [(map(select(.conclusion == "failure")) | length), length] | @tsv else empty end' <<< "$runs" 2>/dev/null)"
    if [ -z "${total:-}" ] || [ "$total" = 0 ]; then
      emit_clear_or_violation '{"scope":"pipeline"}' "scope" 0 no \
        "the checks are not red more often than their bound" "no finished run is recorded in the window"
      exit 0
    fi
    rate=$(awk -v r="$red" -v t="$total" 'BEGIN{printf "%.1f", (r * 100) / t}')
    over=no; awk -v x="$rate" -v t="$threshold" 'BEGIN{exit !(x > t)}' && over=yes
    emit_clear_or_violation '{"scope":"pipeline"}' "scope" "$rate" "$over" \
      "the checks come back red more often than their bound" \
      "$red of the last $total finished runs are red (${rate} %), against a bound of ${threshold} %"
    ;;

  *)
    sensors_emit_error '{"row":"unknown"}' "unknown-row"
    ;;
esac
