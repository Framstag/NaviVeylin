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
# `--derive` is the path where nobody names the outcome (issue #1208): the outcome comes from the predicate class
# `issues_derive_answer` in `tools/issues/lib.sh`, which answers the first clause of the item's own record that holds,
# and the answer records the verdicts it was reached by. A record that meets no clause is refused before any write;
# a verb or a `--decision` beside the flag is refused, because the verb says a person judged the outcome.
#
# Exit: 0 answered, 2 usage, 3 policy, "this item awaits no decision" or "this record derives no outcome".
#
# Usage: answer.sh <issue> (--decision <text>|--derive) [--continue|--device|--park|--retire]
#                  [--evidence <text>] [--profile <path>] [--json]
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/issues/lib.sh
source "$here/lib.sh"

issue=""
decision=""
outcome="continue"
evidence=""
profile_arg=""
json=0
derive=0
verb=0
predicates=""
while [ $# -gt 0 ]; do
  case "$1" in
    --decision) need_value "$@"; decision="${2:-}"; shift 2 ;;
    --continue) outcome="continue"; verb=1; shift ;;
    --device) outcome="device"; verb=1; shift ;;
    --park) outcome="park"; verb=1; shift ;;
    --retire) outcome="retire"; verb=1; shift ;;
    --derive) derive=1; shift ;;
    --evidence) need_value "$@"; evidence="${2:-}"; shift 2 ;;
    --profile) need_value "$@"; profile_arg="${2:-}"; shift 2 ;;
    --json) json=1; shift ;;
    -h|--help) sed -n '2,25p' "$0"; exit 0 ;;
    --*) issues_die "answer: unknown argument $1" ;;
    *) [ -z "$issue" ] || issues_die "answer: issue given twice"; issue="$1"; shift ;;
  esac
done

case "$issue" in ''|*[!0-9]*) issues_die "answer: usage: answer.sh <issue> (--decision <text>|--derive) [--continue|--device|--park|--retire]" ;; esac
if [ "$derive" -eq 1 ]; then
  [ "$verb" -eq 0 ] || issues_die "answer: --derive takes no verb — one call names one answer, and the outcome a predicate answered is not the one a person judged"
  [ -z "$decision" ] || issues_die "answer: --derive takes no --decision — the text an answer records is the derived decision's, not a second claim beside it"
fi
[ "$derive" -eq 1 ] || [ -n "$decision" ] || issues_die "answer: --decision is required — an answer nobody can read is not an answer"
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

# 1a. the outcome the record settles is not a person's to name (issue #1208): the class answers the first clause that
# holds over the item's own record — the escalation it carries, then the decision a person typed beside it — and every
# clause it was reached by rides in the answer's comment. A record that meets none is refused here, before either
# write, so an item whose record settles nothing gains no comment and no state.
if [ "$derive" -eq 1 ]; then
  record=$(printf '%s' "$current" | jq -r '[(.comments // [])[] | .body // ""] | join("\n")')
  derived=$(issues_derive_answer "$record" "$issue") || derived=""
  # The four fields are tab-separated and any of them may be empty, so the split is done on a non-blank IFS character:
  # `read` with a tab IFS merges the empty fields a refusal carries into one.
  sep=$'\x01'
  IFS=$sep read -r outcome decision evidence predicates <<< "${derived//$'\t'/$sep}"
  if [ "$outcome" = "-" ]; then
    printf 'answer: #%s derives no outcome — %s\n' "$issue" "$predicates" >&2
    exit "$ISSUES_EXIT_POLICY"
  fi
fi

# 1. the answer, on the item, before anything changes state — with the question it answers. A bare
# "Decision: 2" is only readable beside the option list it refers to, and a later escalation numbers its own
# options from 1, so the same answer would silently mean a different option (issue #196: recorded at 04:52, the
# same fork re-asked at 08:48, and the recorded `2` no longer named what it had answered). The question is read
# the way the queue prints it — the last comment's first non-empty line — and carried on a marker line, so the
# work package can quote it beside the answer rather than guessing which comment it belonged to.
question=$(issues_question_of "$(printf '%s' "$current" | jq -c '(.comments // []) | last // {}')")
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
# A derived answer says which clause answered it and on which clause every other failed (issue #1208), on the marker
# beside the answer's own and the park's: a reader who disagrees with the outcome reads the derivation instead of
# re-running it blind, and both readers of an answer are already bound to that home.
[ -n "$predicates" ] && answer_comment="$answer_comment"$'\n'"${ISSUES_PREDICATE_MARKER}${predicates} -->"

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
  jq -n --argjson issue "$issue" --arg outcome "$outcome" --arg decision "$decision" --arg predicates "$predicates" \
    '{answered: true, issue: $issue, outcome: $outcome, decision: $decision, predicates: $predicates}'
else
  printf 'answered #%s (%s): %s\n' "$issue" "$outcome" "$decision"
fi
exit "$ISSUES_EXIT_OK"
