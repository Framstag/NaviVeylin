#!/usr/bin/env bash
# poll.sh — what moved since the previous reading of the tracker (issue #1343, the reader half of #1175).
#
# The pre-screen reads the tracker once, at the start, and never again: a person who answers a decision at 03:00
# waits for the next run's screen. This is the cheap reader that can be asked again — one listing of the labelled
# set, compared against the reading kept beside the run's state, answering **only the items whose state moved**.
# Bodies are read for those items alone, one query each, which is the rate limit the item names as its constraint.
#
# A full read is refused, not trusted: the window is the tracker's counted set plus one (`issues_set_window`), and
# a listing that comes back that full is refused by `issues_set_covered` rather than reported as the whole set —
# the rule `tools/issues/decisions.sh` already applies to its own window.
#
# A failed poll is a line, not a stopped run: the caller reads the exit status, records it and carries on. That is
# the discipline the pre-screen's unreadable item already has, and the reason this refuses rather than dies.
#
# Usage: poll.sh [--reading <path>] [--window <n>] [--bodies] [--json]
# Exit: 0 the reading was taken (moved or steady), 3 the read was refused or the tracker unreadable.
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/loop/lib.sh
source "$here/lib.sh"

# The state file's own directory is resolved by `loop_resolve`, and the profile's keys come with it: a reader that
# guessed its own path would keep its reading somewhere no other phase looks.
loop_resolve
# The tracker's own repository is what the counted set is asked for (`issues_set_window`); the loop's own
# resolution names the profile and the tree, not the repository, so this reader resolves it the way every issue
# script does.
issues_resolve
reading=""
window_override=""
bodies=0
json=0
while [ $# -gt 0 ]; do
  case "$1" in
    --reading) need_value "$@"; reading="${2:-}"; shift 2 ;;
    --window) need_value "$@"; window_override="${2:-}"; shift 2 ;;
    --bodies) bodies=1; shift ;;
    --json) json=1; shift ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) printf 'poll: unknown argument %s\n' "$1" >&2; exit 2 ;;
  esac
done
# The reading sits beside the state file, so one run's reading is one run's business and a second reader of the
# same tree cannot mistake another run's reading for its own.
if [ -z "$reading" ]; then
  reading="$(dirname "$LOOP_STATE_FILE")/poll-reading.json"
fi

# One read of the counted set, with the window that makes a short answer visible (#1093). `updatedAt` is asked for
# because it is what a comment or a label edit moves; bodies are deliberately not asked for, because they are the
# cost this reader exists to avoid.
if [ -n "$window_override" ]; then
  case "$window_override" in ''|*[!0-9]*) printf 'poll: --window needs a number\n' >&2; exit 2 ;; esac
  window="$window_override"
else
  window=$(issues_set_window all) || exit 3
fi
listing=$(gh issue list --state all --limit "$window" --json number,state,labels,updatedAt 2>/dev/null) || {
  printf 'poll: the tracker could not be read\n' >&2
  exit 3
}
count=$(printf '%s' "$listing" | jq 'length' 2>/dev/null) || {
  printf 'poll: the tracker answered with something that is not a list\n' >&2
  exit 3
}
# `issues_set_covered` refuses by exiting with the tooling's own policy status, so the refusal a caller reads is the
# rule's word (`issue-set-uncovered`) and not a second sentence this reader invents around it.
issues_set_covered "$((window - 1))" "$window" "$count"

# The reading in the shape the comparison needs: a number per item, its state, its label set and the stamp the
# tracker moves on every edit. A label set is sorted, so the same labels in another order are not a move.
current=$(printf '%s' "$listing" | jq -c '
  [ .[] | {key: (.number | tostring),
           value: {state: (.state // ""), updatedAt: (.updatedAt // ""),
                   labels: ([ (.labels // [])[] | if type == "string" then . else .name end ] | sort)}} ]
  | from_entries' 2>/dev/null) || {
  printf 'poll: the reading could not be compared\n' >&2
  exit 3
}

previous='{}'
if [ -f "$reading" ]; then
  previous=$(jq -c '.' "$reading" 2>/dev/null) || {
    # A reading that cannot be parsed is not a steady state: everything in the current read is named instead of
    # nothing, which is the failure that costs a second read rather than the one that hides a move.
    previous='{}'
  }
fi

moved=$(jq -c --argjson prev "$previous" '
  [ . as $now
    | $now | to_entries[]
    | . as $e
    | ($prev[$e.key] // null) as $was
    | (if $was == null then "new"
       elif $was.updatedAt != $e.value.updatedAt then "edited"
       elif $was.state != $e.value.state then "state"
       elif $was.labels != $e.value.labels then "labels"
       else "" end) as $why
    | select($why != "")
    | {number: ($e.key | tonumber), why: $why} ]' <<< "$current") || {
  printf 'poll: the comparison could not be made\n' >&2
  exit 3
}

# The reading is written after the comparison and before the bodies are read: a body read that fails must not make
# the next poll name the same item again for a move this reader already reported.
mkdir -p "$(dirname "$reading")" 2>/dev/null || true
printf '%s\n' "$current" > "$reading" 2>/dev/null || true

if [ "$bodies" = 1 ]; then
  # One query per moved item, and only for those: the item's own body is what a scheduler rule reads, and a listing
  # never carries it.
  enriched='[]'
  while IFS= read -r number; do
    [ -n "$number" ] || continue
    body=$(loop_issue_json "$number" 2>/dev/null | jq -r '.body // ""' 2>/dev/null) || body=""
    enriched=$(printf '%s' "$enriched" | jq -c --argjson n "$number" --arg b "$body" \
      '. + [{number: $n, body: $b}]')
  done < <(printf '%s' "$moved" | jq -r '.[].number')
  moved=$(printf '%s' "$moved" | jq -c --argjson bodies "$enriched" \
    '[ .[] | . as $m | . + {body: (($bodies[] | select(.number == $m.number) | .body) // "")} ]')
fi

if [ "$json" = 1 ]; then
  printf '%s\n' "$moved"
else
  printf '%s' "$moved" | jq -r '.[] | "\(.number)\t\(.why)"'
fi
exit 0
