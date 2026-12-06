#!/usr/bin/env bash
# Answer a decision: record the answer on the item, then perform the transition it implies.
#
# The answer path exists because the alternative was folklore — a person had to know that the labels *are* the
# mode, that the answer is a comment, which state to set back, and that `agent/eligible` can only be removed in
# the tracker's UI (#194). Every write here goes through `tools/issues/update.sh` or `tools/issues/close.sh`, so
# the reserved-label refusal, the closed vocabulary and "evidence before closure" apply unchanged; this script
# decides *which* writes, never how one is made.
#
# The answer is recorded before the state changes: a state without its reason is the record #192 is about.
#
# `--park` is the fourth outcome and the only one that writes no state: the item is answered with a decision to wait,
# so it keeps the label that makes it answerable and the status it already carries (issue #845), and the queue prints
# it as `parked: <the first clause of the decision>` instead of the question — the question is settled, and what a
# reader needs now is the condition.
#
# Exit: 0 answered, 2 usage, 3 policy or "this item awaits no decision".
#
# The shadow (issue #1170): the comment carries what the fork's own recommendation would have answered beside what
# the person did — the sample a disagreement rate is read off. The recommendation is recorded where the fork is made,
# on a `<!-- recommend: <outcome> -->` line in the escalation comment that poses it, and `--recommended <outcome>`
# states it for a fork whose escalation carries none. It applies nothing: no state, label or queue read changes
# because of those lines, and an answer given in the tracker's web UI carries none, so it falls out of the sample.
#
# Usage: answer.sh <issue> --decision <text> [--continue|--device|--park|--retire]
#                  [--recommended <continue|device|park|retire>]
#                  [--evidence <text>] [--profile <path>] [--json]
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/issues/lib.sh
source "$here/lib.sh"

issue=""
decision=""
outcome="continue"
evidence=""
recommended=""
profile_arg=""
json=0
while [ $# -gt 0 ]; do
  case "$1" in
    --decision) need_value "$@"; decision="${2:-}"; shift 2 ;;
    --continue) outcome="continue"; shift ;;
    --device) outcome="device"; shift ;;
    --park) outcome="park"; shift ;;
    --retire) outcome="retire"; shift ;;
    --recommended) need_value "$@"; recommended="${2:-}"; shift 2 ;;
    --evidence) need_value "$@"; evidence="${2:-}"; shift 2 ;;
    --profile) need_value "$@"; profile_arg="${2:-}"; shift 2 ;;
    --json) json=1; shift ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    --*) issues_die "answer: unknown argument $1" ;;
    *) [ -z "$issue" ] || issues_die "answer: issue given twice"; issue="$1"; shift ;;
  esac
done

case "$issue" in ''|*[!0-9]*) issues_die "answer: usage: answer.sh <issue> --decision <text> [--continue|--device|--park|--retire]" ;; esac
[ -n "$decision" ] || issues_die "answer: --decision is required — an answer nobody can read is not an answer"
case "$recommended" in
  ""|continue|device|park|retire) ;;
  *) issues_die "answer: --recommended takes continue, device, park or retire — '$recommended' is not one of the four outcomes an answer performs, and a shadow that names a fifth cannot be compared with one" ;;
esac
case "$outcome" in
  retire) [ -n "$evidence" ] || issues_die "answer: --retire needs --evidence — a closure without its proof is refused by the tooling anyway" ;;
esac

issues_resolve "$profile_arg"
profile="$ISSUES_PROFILE"
separator=$(issues_profile_value namespaceSeparator)
separator="${separator:-/}"

decision_agent=$(jq -r '.roles.decisionAgent // empty' "$profile")
open_status=$(jq -r '.roles.openStatus // empty' "$profile")
device_status=$(jq -r '.roles.deviceStatus // empty' "$profile")
[ -n "$decision_agent" ] || issues_die "answer: the profile's roles section declares no decisionAgent"
[ -n "$open_status" ] || issues_die "answer: the profile's roles section declares no openStatus"
decision_label="agent${separator}${decision_agent}"

issues_preflight "$profile"

# Only an item that carries the decision label awaits one. Answering anything else is a different write — closing
# a fixed item, re-opening a refuted one — and this verb must not become a way around those gates.
current=$(gh issue view "$issue" --json number,labels,state,comments)
labels=$(printf '%s' "$current" | jq -c '[.labels[]? | if type == "string" then {name: .} else . end]')
if ! printf '%s' "$labels" | jq -e --arg l "$decision_label" 'any(.[]; .name == $l)' >/dev/null; then
  # An item the run put in the shaping inbox awaits no decision either, but its refusal says where it *is*
  # waiting — a reader who is told "there is nothing to answer" has one queue fewer to find (capability
  # `shaping-inbox`).
  shaping_role=$(jq -r '.roles.shapingAgent // empty' "$profile")
  if [ -n "$shaping_role" ] && printf '%s' "$labels" | jq -e --arg l "agent${separator}${shaping_role}" \
    'any(.[]; .name == $l)' >/dev/null; then
    printf 'answer: #%s awaits no decision — it carries agent%s%s, so it waits in the shaping inbox (tools/issues/shaping.sh lists it) and a person reshapes it with tools/issues/update.sh\n' \
      "$issue" "$separator" "$shaping_role" >&2
    exit "$ISSUES_EXIT_POLICY"
  fi
  printf 'answer: #%s carries no %s — it awaits no decision, so there is nothing to answer\n' "$issue" "$decision_label" >&2
  exit "$ISSUES_EXIT_POLICY"
fi

# 1. the answer, on the item, before anything changes state — with the question it answers. A bare
# "Decision: 2" is only readable beside the option list it refers to, and a later escalation numbers its own
# options from 1, so the same answer would silently mean a different option (issue #196: recorded at 04:52, the
# same fork re-asked at 08:48, and the recorded `2` no longer named what it had answered). The question is read
# the way the queue prints it — the last comment's first non-empty line — and carried on a marker line, so the
# work package can quote it beside the answer rather than guessing which comment it belonged to.
question=$(issues_question_of "$(printf '%s' "$current" | jq -c '(.comments // []) | last // {}')")
# The recommendation the fork recorded where it was made (issue #1170): read off the same escalation comment the
# question comes from. `--recommended` states it for a fork whose escalation carries no marker, and it wins over the
# marker, because the sheet in the answerer's hand is the later reading of the same recommendation.
[ -n "$recommended" ] ||
  recommended=$(issues_recommendation_of "$(printf '%s' "$current" | jq -c '(.comments // []) | last // {}')")
# A `>` in the quotation would close the marker early, and the marker must stay one line and readable.
question=${question//>/}
question_limit=2000
if [ "${#question}" -gt "$question_limit" ]; then
  question="${question:0:$question_limit} … (clipped at $question_limit characters)"
fi
# The two halves an answer is made of live in `tools/issues/lib.sh` (issue #845): the writer below reads them and
# `decisions.sh` reads the same two, so this writer and the queue's reader keep one copy rather than two.
answer_comment="${ISSUES_ANSWER_PREFIX}${decision}"
[ -n "$question" ] && answer_comment="$answer_comment"$'\n'"${ISSUES_ANSWER_MARKER}${question} -->"
# A park says it is one (issue #859). The shape above says what a comment is, not who wrote it — the filing path
# records a tier-B finding's answered forks in that same shape, and the decision label can reach such an item later —
# so the mark is the one line that tells the queue this answer came from `--park`. It rides in the same comment,
# because a park is still one answer written through the same writer.
[ "$outcome" = "park" ] && answer_comment="$answer_comment"$'\n'"${ISSUES_PARK_MARKER}"
# The shadow rides in the same comment (issue #1170): the rule's answer where a caller stated one, and the outcome
# this answer performed in every case, so a reader compares two lines of one body rather than joining two comments
# that may be an answer apart. `none` is a value, not a missing line: a fork nobody shadowed is part of the sample's
# denominator, and a line left out would be indistinguishable from an answer written before the shadow existed.
if [ -n "$recommended" ]; then
  answer_comment="$answer_comment"$'\n'"${ISSUES_SHADOW_FIRED}yes"$'\n'"${ISSUES_SHADOW_ANSWER}${recommended}"
else
  answer_comment="$answer_comment"$'\n'"${ISSUES_SHADOW_FIRED}no"$'\n'"${ISSUES_SHADOW_ANSWER}none"
fi
answer_comment="$answer_comment"$'\n'"${ISSUES_SHADOW_ANSWERED}${outcome}"

bash "$here/update.sh" "$issue" --comment "$answer_comment" >/dev/null || exit $?

# 2. the transition the answer implies.
case "$outcome" in
  park)
    # The park is the answer and nothing else: the item keeps the decision label — so it stays in the queue and a
    # later answer may still continue or retire it — and keeps the status it already carries (issue #845).
    ;;
  continue|device)
    status="$open_status"
    [ "$outcome" = "device" ] && { status="$device_status"; [ -n "$status" ] || issues_die "answer: the profile's roles section declares no deviceStatus"; }
    bash "$here/update.sh" "$issue" --remove-label "$decision_label" --status "$status" >/dev/null || exit $?
    ;;
  retire)
    bash "$here/update.sh" "$issue" --remove-label "$decision_label" >/dev/null || exit $?
    bash "$here/close.sh" "$issue" --reason "$decision" --evidence "$evidence" --not-planned >/dev/null || exit $?
    ;;
esac

if [ "$json" -eq 1 ]; then
  jq -n --argjson issue "$issue" --arg outcome "$outcome" --arg decision "$decision" \
    '{answered: true, issue: $issue, outcome: $outcome, decision: $decision}'
else
  printf 'answered #%s (%s): %s\n' "$issue" "$outcome" "$decision"
fi
exit "$ISSUES_EXIT_OK"
