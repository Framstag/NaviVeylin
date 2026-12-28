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
# `--derive` is the other way to reach an outcome (issue #1208): the outcome, the decision to record and a closure's
# proof are read off the item's own record by `issues_derive_answer`, and the answer's comment names the verdicts it
# was reached by. The caller's verb and a derivation are not one call — a verb says a person judged the outcome, and
# the derived path exists because nobody did — so a verb, `--decision` and `--evidence` are all refused beside it, and
# an item whose record settles nothing is refused with the clause each predicate failed on, beside the condition it met
# (#1210: a retirement's proof is the archived evidence its own predicate read, so neither it nor the outcome is typed).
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
#        answer.sh <issue> --derive [--profile <path>] [--json]
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/issues/lib.sh
source "$here/lib.sh"

issue=""
decision=""
outcome="continue"
verb_given=0
derive=0
evidence=""
recommended=""
profile_arg=""
json=0
while [ $# -gt 0 ]; do
  case "$1" in
    --decision) need_value "$@"; decision="${2:-}"; shift 2 ;;
    --continue) verb_given=1; outcome="continue"; shift ;;
    --device) verb_given=1; outcome="device"; shift ;;
    --park) verb_given=1; outcome="park"; shift ;;
    --retire) verb_given=1; outcome="retire"; shift ;;
    --recommended) need_value "$@"; recommended="${2:-}"; shift 2 ;;
    --derive) derive=1; shift ;;
    --evidence) need_value "$@"; evidence="${2:-}"; shift 2 ;;
    --profile) need_value "$@"; profile_arg="${2:-}"; shift 2 ;;
    --json) json=1; shift ;;
    -h|--help) sed -n '2,28p' "$0"; exit 0 ;;
    --*) issues_die "answer: unknown argument $1" ;;
    *) [ -z "$issue" ] || issues_die "answer: issue given twice"; issue="$1"; shift ;;
  esac
done

case "$issue" in ''|*[!0-9]*) issues_die "answer: usage: answer.sh <issue> --decision <text> [--continue|--device|--park|--retire] | --derive" ;; esac
if [ "$derive" -eq 1 ]; then
  [ "$verb_given" -eq 0 ] ||
    issues_die "answer: --derive is one call and a verb another — a verb says a person judged the outcome, and the derived path exists because nobody did"
  [ -z "$decision" ] ||
    issues_die "answer: --derive takes the decision from the item's record — --decision is the verb path's text"
  [ -z "$evidence" ] ||
    issues_die "answer: --derive takes a closure's proof from the item's record — --evidence is the verb path's text"
else
  [ -n "$decision" ] || issues_die "answer: --decision is required — an answer nobody can read is not an answer"
case "$recommended" in
  ""|continue|device|park|retire) ;;
  *) issues_die "answer: --recommended takes continue, device, park or retire — '$recommended' is not one of the four outcomes an answer performs, and a shadow that names a fifth cannot be compared with one" ;;
esac
fi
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
current=$(gh issue view "$issue" --json number,labels,state,comments,body) || exit $?
current=$(issues_filter_comments "$current") ||
  issues_die "answer: the item's comments could not be filtered through the profile's allowlist"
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

# The outcome, when the caller did not name one (issue #1208). `issues_derive_answer` answers every predicate over
# the item's own record in its declared order; when none holds, nothing is written and the refusal owes each clause —
# a caller who asked for a derivation has to know what the record would have had to name.
derive_rows=""
derived_verdicts=""
if [ "$derive" -eq 1 ]; then
  if ! derive_rows=$(issues_derive_answer "$current"); then
    {
      printf 'answer: #%s derives no outcome — no predicate over its record holds:\n' "$issue"
      while IFS=$'\t' read -r predicate clause why; do
        printf '  %s: %s%s\n' "$predicate" "$clause" "${why:+ — $why}"
      done <<< "$(printf '%s\n' "$derive_rows" | awk -F'\t' '{ print $1 "\t" $3 "\t" $6 }')"
    } >&2
    exit "$ISSUES_EXIT_POLICY"
  fi
  # The first row that holds is the outcome — the class answers in the order it decided that on. The row carries
  # `name<TAB>held<TAB>clause<TAB>decision<TAB>proof`, so the three fields the answer needs are handed on under their
  # own names: read straight off the row, `decision` would take the verdict and `proof` the clause (issue #1209 is
  # the first held row, so the answer path had never been asked for them).
  IFS=$'\t' read -r outcome decision proof <<< "$(printf '%s\n' "$derive_rows" | awk -F'\t' -v held="$(issues_held_verdict)" '$2 == held { print $1 "\t" $4 "\t" $5; exit }')"
  [ -n "$decision" ] ||
    issues_die "answer: --derive reached '$outcome' and the predicate names no decision to record"
  # A closure closes on its proof (#1210), and a derived retirement's proof is the archived evidence its own predicate
  # read — so the guard is on what the predicate handed on, not on a text the caller never types.
  if [ "$outcome" = "retire" ]; then
    [ -n "$proof" ] ||
      issues_die "answer: --derive reached 'retire' and the predicate names no evidence to close on"
    evidence="$proof"
  fi
  # The verdicts it was reached by, one line, in the comment: why this outcome rather than another is the one thing
  # a reader of a derived answer cannot infer from the outcome itself.
  derived_verdicts=$(printf '%s\n' "$derive_rows" | awk -F'\t' '{ printf "%s%s=%s", sep, $1, $2; sep = " " }')
fi

# 1. the answer, on the item, before anything changes state — with the question it answers. A bare
# "Decision: 2" is only readable beside the option list it refers to, and a later escalation numbers its own
# options from 1, so the same answer would silently mean a different option (issue #196: recorded at 04:52, the
# same fork re-asked at 08:48, and the recorded `2` no longer named what it had answered). The question is read
# the way the queue prints it — the last comment's first non-empty line — and carried on a marker line, so the
# work package can quote it beside the answer rather than guessing which comment it belonged to.
question=$(issues_question_of "$(printf '%s' "$current" | jq -c '(.comments // []) | last // {}')")
# A `>` in the quotation would close the marker early, and the marker must stay one line and readable.
# The recommendation the fork recorded where it was made (issue #1170): read off the same escalation comment the
# question comes from. `--recommended` states it for a fork whose escalation carries no marker, and it wins over the
# marker, because the sheet in the answerer's hand is the later reading of the same recommendation.
[ -n "$recommended" ] ||
  recommended=$(issues_recommendation_of "$(printf '%s' "$current" | jq -c '(.comments // []) | last // {}')")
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
# because a park is still one answer written through the same writer. [#1208] A derived answer closes the comment with
# the verdicts it was reached by, beside the same two marks rather than in a shape of its own, so the queue reads a
# derived park as a park. [#1210] A retirement carries its own mark for the same reason — typed or derived, because a
# `retired:` decision has the shape of a filed finding's recorded answer and the mark is what tells the two apart.
# [#1211] A continue carries its mark for that same reason, typed or derived.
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
[ "$outcome" = "retire" ] && answer_comment="$answer_comment"$'\n'"${ISSUES_RETIRE_MARKER}"
[ "$outcome" = "continue" ] && answer_comment="$answer_comment"$'\n'"${ISSUES_CONTINUE_MARKER}"
[ "$derive" -eq 1 ] && answer_comment="$answer_comment"$'\n'"${ISSUES_DERIVED_MARKER}${derived_verdicts} -->"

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
