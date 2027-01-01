#!/usr/bin/env bash
# Close one issue — the only terminal state this tooling has.
#
# A closure requires a reason and the evidence for it; the policy pass runs first, so an issue that fails the
# gate is not touched at all. The reason is posted as a comment before the issue is closed, so a closure is
# auditable and reversible, and `state_reason` records whether it was a completed fix or a person's decision
# not to act (design D6).
#
# `--comment-only` posts that same reason-and-evidence comment and leaves the issue open: it is the
# "closure left to a person" path (`agent-issue-loop`, D8), where the run has finished its work and the
# decision to close is not the run's. The comment is the deliverable either way, which is why it lives here
# rather than in a second writer beside the close.
#
# `--sensor <id>` is the ownership scope a check closes under (`sensor-registry-and-metric-issues`, D7):
# the policy pass runs first, and then the issue must carry that check's *own* label — an issue the check
# does not own is refused with exit 3 and nothing is written. A check's issues are authorised by the row
# that declared the check rather than by the automation opt-in, so `missing-eligibility-label` alone does
# not stop a sensor-scoped close; every other refusal does, and the scope check is what bounds a subverted
# or buggy sensor. A check closes a completed fix, never a person's decision, so `--not-planned` is
# refused beside `--sensor`.
#
# `--landed <ref>` is the commit the closure's claim rests on (#715): the evidence a loop closure cites is the
# item's *branch*, and a branch is exactly what the base may carry none of — five items read
# `CLOSED status/fixed-by` on 2026-10-30 while their commits sat on a branch the base never received. A completed
# closure that names a commit refuses with exit 3 and the reason `not-on-base` unless `git merge-base --is-ancestor`
# finds it on the ref the base's remote holds (`origin/<baseBranch>`, or the local branch where this tree carries
# no remote-tracking ref for it; the profile's `baseBranch` names the branch, falling back to the repository's own
# default branch where the profile names none), because a commit `adopt-item` left on the local base alone is not a
# fix the remote has (#1816). The refusal names the ref, the base branch and the landing the item still needs. It is
# refused before the first write, so nothing is posted, labelled or closed. A closure that names no commit is
# untouched: a person's not-planned retirement and a check's metric closure make no claim about a commit, which is
# why `--not-planned` refuses `--landed` as a usage error rather than checking a landing nothing landed.
#
# `--retire-container` retires a container whose every child is closed (#1838). A container is refused as work by
# the pre-screen (`tools/loop/prescreen.sh`), so it never carries the opt-in label that authorises unattended work,
# and the closure path the opt-in gates could not close the one item whose work is finished by definition: a
# container whose children are all closed. This path is that item's own — it reads the container's children from
# the tracker, refuses unless every one of them is closed, posts the census of those children as the closure's
# evidence, and records the settled state a retirement records under its own reason code, `container_closed`,
# with no opt-in label written and none required. The opt-in's refusal stands for everything else: an ordinary
# item without the label is still refused with `missing-eligibility-label`.
#
# `--retire-containers` is that path as a maintenance pass: it reads every open container in the tracker, retires
# the ones whose children are all closed and reports the ones it left alone — a container with an open child is
# not finished, and retiring it would assert work that is not done.
#
# There is no delete path in this tooling, and this script adds none: the issue is the only record of a
# finding.
#
# A closure leaves the item in the settled state the profile names, not in the one it arrived with: the
# `closeStatus` (`retiredStatus` beside `--not-planned`) is written through `update.sh` before `gh issue
# close`, so `status/*` states one thing about a closed item whatever closed it (#181, #188).
#
# Exit: 0 closed (or commented), 2 usage, 3 policy.
#
# Usage: close.sh <issue-number> --reason <text> --evidence <text> [--landed <ref>] [--not-planned]
#                  [--comment-only] [--sensor <id>] [--json] [--profile <path>]
#        close.sh <issue-number> --retire-container --reason <text> [--evidence <text>]
#        close.sh --retire-containers [--profile <path>]
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/issues/lib.sh
source "$here/lib.sh"

# ── the container's census (#1838) ────────────────────────────────────────────────────────────────
#
# A container is never work: the pre-screen refuses it as work by type, so it never carries the opt-in label
# that authorises unattended work, and the closure path that label gates could not close the one item whose
# work is finished by definition — a container whose every sub-issue is closed. This is that item's own path:
# it reads the container's sub-issues from the tracker, refuses unless every one of them is closed, posts the
# census of those sub-issues as the closure's evidence, and records the settled state a retirement records
# under its own reason code, `container_closed`, with no opt-in label written and none required.
#
# The tracker is read whole, once, with the fields the census reads: a container's children are the items that
# name it as their parent, and their state says whether they are closed. The window is the counted set plus one
# and a read that comes back full is refused (`issue-set-uncovered`), so a census is never taken over a set the
# read could not cover (#1093).

issues_tracker_set() { # → the whole tracker, with the fields a census reads
  local window count list
  window=$(issues_set_window all) || return $?
  list=$(gh issue list --state all --limit "$window" \
    --json number,title,labels,body,issueType,parent,state 2>/dev/null) || return $?
  count=$(printf '%s' "$list" | jq 'length' 2>/dev/null) || count=""
  case "$count" in
    ''|*[!0-9]*) issues_die "close: the tracker's answer is not a countable issue array" ;;
  esac
  issues_set_covered "$((window - 1))" "$window" "$count"
  printf '%s' "$list"
}

# The sub-issues of a container, one per line: the number and the state (#1838). The relation is the tracker's
# own — an item names its parent — so nothing here parses prose.
container_children() { # <tracker-json> <container-number> → "number<TAB>state" per line
  printf '%s' "$1" | jq -r --argjson n "$2" '
    def parentnumber: if type == "object" then (.number // "") else (. // "") end;
    .[]
    | select((.parent | parentnumber | tostring) == ($n | tostring))
    | [(.number | tostring), (.state // "OPEN")] | @tsv'
}

# The type an item carries, as the tracker states it (#911): a container is an item of the profile's
# `roles.containerType`, and the census is only about such an item.
container_type_of() { # <tracker-json> <number> → the type name, or nothing
  printf '%s' "$1" | jq -r --argjson n "$2" '
    [ .[] | select(.number == $n)
      | .issueType | if type == "object" then (.name // "") else (. // "") end ][0] // ""'
}

[ $# -gt 0 ] || issues_die "close: usage: close.sh <issue-number> --reason <text> --evidence <text> [--not-planned] | close.sh <issue-number> --retire-container | close.sh --retire-containers"

# The maintenance pass takes no item: it finds the containers itself (#1838).
number=""
sweep=0
if [ "${1:-}" = "--retire-containers" ]; then
  sweep=1
  shift
else
  number="$1"
  shift
  case "$number" in
    ''|*[!0-9]*) issues_die "close: '$number' is not an issue number" ;;
  esac
fi

profile_arg=""
json=0
reason=""
evidence=""
state_reason="completed"
comment_only=0
sensor_id=""
landed=""
retire_container=0
while [ $# -gt 0 ]; do
  case "$1" in
    --profile) need_value "$@"; profile_arg="${2:-}"; shift 2 ;;
    --reason) need_value "$@"; reason="${2:-}"; shift 2 ;;
    --evidence) need_value "$@"; evidence="${2:-}"; shift 2 ;;
    --landed) need_value "$@"; landed="${2:-}"; shift 2 ;;
    --not-planned) state_reason="not_planned"; shift ;;
    --comment-only) comment_only=1; shift ;;
    --sensor) need_value "$@"; sensor_id="${2:-}"; shift 2 ;;
    --retire-container) retire_container=1; shift ;;
    --retire-containers) sweep=1; shift ;;
    --json) json=1; shift ;;
    -h|--help) sed -n '2,32p' "$0"; exit 0 ;;
    *) issues_die "close: unknown argument $1" ;;
  esac
done

# A container's retirement carries the census of its children as its evidence, so it owes no `--evidence` of
# its own (#1838), and the reason it carries is derived from the census unless the caller names one. Every
# other closure still owes a reason and its evidence.
if [ "$retire_container" -eq 1 ] || [ "$sweep" -eq 1 ]; then
  # A container's retirement is its own record: it is not a person's decision not to act, not a check's completed
  # fix and not a commit that landed, so it is closed under its own reason code.
  [ "$state_reason" = "completed" ] || issues_die \
    "close: --retire-container records a container's own retirement — it is not a person's decision not to act"
  [ -z "$sensor_id" ] || issues_die \
    "close: --retire-container retires a container whose children are closed — a check's completed fix is a different record"
  [ -z "$landed" ] || issues_die \
    "close: --retire-container records that a container's children were closed — it names no commit"
  [ "$comment_only" -eq 0 ] || issues_die \
    "close: --retire-container retires the container — a comment-only call leaves it open, which is not a retirement"
  state_reason="container_closed"
else
  [ -n "$reason" ] || issues_die "close: --reason is required — a closure carries the reason it was made"
  [ -n "$evidence" ] || issues_die "close: --evidence is required — a closure carries the evidence for it"
fi
# A not-planned closure asserts that nothing landed, so a commit beside it is a usage error and not a claim to
# check (#715): the verdict and the commit say opposite things, and no refusal below could read both.
if [ -n "$landed" ] && [ "$state_reason" = "not_planned" ]; then
  issues_die "close: --landed names the commit the fix landed as — a not-planned closure records that nothing landed, so it names none"
fi

issues_resolve "$profile_arg"
profile="$ISSUES_PROFILE"

sensor_label=""
if [ -n "$sensor_id" ]; then
  [ "$state_reason" = "completed" ] ||
    issues_die "close: --sensor closes a completed fix — a not-planned closure is a person's decision, and the reopen path refuses to reverse it"
  sensor_label=$(issues_sensor_label "$sensor_id")
  [ -n "$sensor_label" ] || issues_refuse "label-opaque" \
    "sensor/$sensor_id is not a declared check — the registry declares: $(issues_sensor_ids | tr '\n' ' ')"
fi

issues_preflight "$profile"

# The census a container's retirement rests on, read before the gate so that the gate knows what the item is
# (#1838). The exemption below is the container's own and reaches nothing else: an item that is not a
# container still refuses with `missing-eligibility-label`, because the opt-in authorises work and a
# non-container's closure is work.
container_type=""
tracker=""
is_container=0
if [ "$retire_container" -eq 1 ] || [ "$sweep" -eq 1 ]; then
  container_type=$(jq -r '.roles.containerType // empty' "$profile")
  [ -n "$container_type" ] || issues_die \
    "close: the profile's roles section declares no containerType — no item can be recognised as a container"
  tracker=$(issues_tracker_set) || issues_die "close: the tracker could not be read"
  if [ "$sweep" -eq 0 ] && [ "$(container_type_of "$tracker" "$number")" = "$container_type" ]; then
    is_container=1
  fi
fi

# The maintenance pass (#1838): it finds the open containers itself, retires the ones whose sub-issues are all
# closed, and reports the ones it left alone — a container with an open sub-issue is not finished, and retiring
# it would assert work that is not done.
if [ "$sweep" -eq 1 ]; then
  [ -z "$number" ] || issues_die "close: --retire-containers takes no item — it finds the containers itself"
  finished=0
  left=0
  sweep_results=()
  for container in $(printf '%s' "$tracker" | jq -r --arg t "$container_type" '
    .[] | select((.state // "OPEN") != "CLOSED")
    | select((.issueType | if type == "object" then (.name // "") else (. // "") end) == $t)
    | .number | tostring'); do
    children=$(container_children "$tracker" "$container")
    if [ -z "$children" ]; then
      left=$((left + 1))
      sweep_results+=("$(printf '%s\t%s\t%s' "$container" left "it names no sub-issue")")
      [ "$json" -eq 1 ] ||
        printf 'left #%s alone — it names no sub-issue, so no census can say that its work is finished\n' "$container"
      continue
    fi
    open_children=$(printf '%s\n' "$children" | awk -F'\t' '$2 != "CLOSED" { print "#" $1 }' | paste -sd', ' -)
    if [ -n "$open_children" ]; then
      left=$((left + 1))
      sweep_results+=("$(printf '%s\t%s\t%s' "$container" left "an open sub-issue remains: $open_children")")
      [ "$json" -eq 1 ] || printf 'left #%s alone — an open sub-issue remains: %s\n' "$container" "$open_children"
      continue
    fi
    # The retirement itself is the single-item path, run again for this container: one closure, one census, one
    # settled state, and the gate's own refusals applying to it as they do to any other closure.
    if out=$(bash "$here/close.sh" "$container" --retire-container --profile "$profile" 2>&1); then
      finished=$((finished + 1))
      sweep_results+=("$(printf '%s\t%s\t%s' "$container" retired "every sub-issue is closed")")
      [ "$json" -eq 1 ] || printf '%s\n' "$out"
    else
      sweep_status=$?
      left=$((left + 1))
      sweep_results+=("$(printf '%s\t%s\t%s' "$container" left "the retirement was refused")")
      printf '%s\n' "$out" >&2
      [ "$json" -eq 1 ] || printf 'left #%s alone — the retirement was refused (exit %s)\n' "$container" "$sweep_status"
    fi
  done
  if [ "$json" -eq 1 ]; then
    jq -n --argjson finished "$finished" --argjson left "$left" \
      --arg raw "$(printf '%s\n' "${sweep_results[@]+"${sweep_results[@]}"}")" '
      {outcome: "swept", retired: $finished, left: $left,
       containers: [$raw | split("\n")[] | select(length > 0)
                    | split("\t") | {issue: .[0], outcome: .[1], detail: (.[2] // "")}]}'
  fi
  exit "$ISSUES_EXIT_OK"
fi

issue=$(gh issue view "$number" --json number,title,labels,body,author 2>/dev/null) \
  || issues_die "close: gh could not read issue #$number"
issue_file=$(mktemp) || issues_die "close: cannot create a temporary file"
trap 'rm -f "$issue_file"' EXIT
printf '%s' "$issue" > "$issue_file"

# The gate. A sensor-scoped close is refused by the author condition and by any refusal other than the
# missing opt-in: the check's own issues are authorised by the row, and its scope is the label below.
# A not-planned closure is exempt from the opt-in for the same reason and no other: it records a person's
# decision not to act, not work performed on the item, and it writes the settled status the item may already
# carry (#251). Every other refusal still stops it, and a *completed* closure still needs the label, because
# that one asserts work the automation did.
out=$(issues_core Policy check "$issue_file" --profile "$profile" 2>&1)
status=$?
reason_code="${out%%:*}"
if [ "$status" -eq 3 ] && [ "$reason_code" = "missing-eligibility-label" ] \
  && { [ -n "$sensor_label" ] || [ "$state_reason" = "not_planned" ] \
    || { [ "$state_reason" = "container_closed" ] && [ "$is_container" -eq 1 ]; }; }; then
  :
elif [ "$status" -eq 3 ]; then
  if [ "$json" -eq 1 ]; then
    jq -n --argjson issue "$number" --arg reason "$reason_code" --arg detail "${out#*: }" \
      '{closed: false, outcome: "refused", issue: $issue, reason: $reason, detail: $detail}'
  else
    printf '%s\n' "$out"
    printf 'close: refusing to close #%s — the gate did not pass, so nothing was posted\n' "$number"
  fi
  exit "$ISSUES_EXIT_POLICY"
elif [ "$status" -ne 0 ]; then
  issues_die "close: policy check failed: $out"
fi

# The census, and the refusals that guard it (#1838). Nothing is written before this: a container that names no
# sub-issue, or that has one sub-issue still open, is left exactly as it was, and the refusal says which
# sub-issue is open.
if [ "$retire_container" -eq 1 ]; then
  [ "$is_container" -eq 1 ] || issues_refuse "not-a-container" \
    "#$number is not a container — a container's retirement is a container's own, and this item is not one"
  children=$(container_children "$tracker" "$number")
  [ -n "$children" ] || issues_refuse "container-no-children" \
    "#$number names no sub-issue, so no census can say that its work is finished"
  open_children=$(printf '%s\n' "$children" | awk -F'\t' '$2 != "CLOSED" { print "#" $1 " (" $2 ")" }' |
    paste -sd', ' -)
  [ -z "$open_children" ] || issues_refuse "container-open-child" \
    "#$number still has an open sub-issue: $open_children — a container is retired when every sub-issue is closed"
  census=$(printf '%s\n' "$children" |
    awk -F'\t' '{ printf "%s#%s (%s)", (n++ ? ", " : ""), $1, tolower($2) }')
  [ -n "$reason" ] || reason="every sub-issue of this container is closed, so the container is retired from the backlog (#1838)"
  evidence="container_closed — the census of its sub-issues: $census"
fi

# The ownership scope, checked after the gate and before any write: a check may act only on an issue that
# carries its own label, whatever the label or the pipeline claims.
if [ -n "$sensor_label" ]; then
  owned=$(printf '%s' "$issue" | jq -r --arg label "$sensor_label" \
    '[.labels[]? | if type == "string" then . else .name end] | index($label) != null')
  if [ "$owned" != "true" ]; then
    if [ "$json" -eq 1 ]; then
      jq -n --argjson issue "$number" --arg expected "$sensor_label" \
        '{closed: false, outcome: "refused", issue: $issue, reason: "sensor-scope", expected: $expected}'
    else
      printf 'sensor-scope: expected %s\n' "$sensor_label"
      printf 'close: refusing to close #%s — it does not carry %s\n' "$number" "$sensor_label"
    fi
    exit "$ISSUES_EXIT_POLICY"
  fi
fi

# The closure's claim, read against the base branch (#715). It sits here — after the gate and the ownership
# scope, before the settled state is resolved and before the first write — so a refused claim leaves the item
# exactly as it was: no comment, no label, no close. A closure that names no commit reads nothing, because such a
# closure asserts no landing: a person's not-planned retirement, a check's metric closure.
if [ -n "$landed" ]; then
  # The branch name is this project's, so the profile carries it: an engine that wrote it would be the project
  # inside the tool (`tools/check-portability.sh`). A profile that records none is read against the repository's
  # own default branch, which is the branch it merges into.
  base_branch=$(jq -r '.baseBranch // empty' "$profile" 2>/dev/null) || base_branch=""
  if [ -z "$base_branch" ]; then
    base_branch=$(git -C "$ISSUES_ROOT" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null) || base_branch=""
    base_branch=${base_branch#origin/}
  fi
  # The claim is read against what the remote holds, not against this working copy (#1816): a loop closure's
  # evidence is the item's branch, and `adopt-item` cherry-picks a finished attempt onto the local base while
  # pushing nothing (#1788), so a commit can sit on `main` alone — the state that closed #1620 on 2026-12-29
  # while `origin/main` never received `aad747128`. A tree that carries no remote-tracking ref for the base
  # falls back to its local branch, which is the only base such a tree has.
  base_name=""
  base_commit=""
  if [ -n "$base_branch" ]; then
    if git -C "$ISSUES_ROOT" rev-parse --verify --quiet "refs/remotes/origin/${base_branch}^{commit}" >/dev/null 2>&1; then
      base_name="origin/${base_branch}"
    elif git -C "$ISSUES_ROOT" rev-parse --verify --quiet "refs/heads/${base_branch}^{commit}" >/dev/null 2>&1; then
      base_name="${base_branch}"
    fi
    if [ -n "$base_name" ]; then
      base_commit=$(git -C "$ISSUES_ROOT" rev-parse --verify --quiet "${base_name}^{commit}" 2>/dev/null) || base_commit=""
    fi
  fi
  # A base branch this tree cannot resolve is no verdict about the item, so it is refused as the unread claim it
  # is rather than reported as a landing that is owed.
  [ -n "$base_commit" ] || issues_refuse "not-on-base" \
    "$landed cannot be read against a base branch — this tree resolves none, so no claim about the item's landing can be checked until the profile's baseBranch names the branch it merges into"
  landed_commit=$(git -C "$ISSUES_ROOT" rev-parse --verify --quiet "${landed}^{commit}" 2>/dev/null) || landed_commit=""
  [ -n "$landed_commit" ] || issues_refuse "not-on-base" \
    "$landed does not resolve in this tree, so no base branch carries it — the item is not fixed in the tree"
  if ! git -C "$ISSUES_ROOT" merge-base --is-ancestor "$landed_commit" "$base_commit" >/dev/null 2>&1; then
    # The refusal names the ref, the base branch and the landing the item still needs — the same sentence the
    # loop's `adopt-item` prints when it is handed a branch that finished and was never landed. A claim read
    # against a remote-tracking ref needs a push rather than a merge: the commit is on this tree's base alone.
    case "$base_name" in
      origin/*) landing_step="publish it with 'git push origin ${base_name#origin/}' and close again" ;;
      *) landing_step="land that branch first (adopt-item merges a finished attempt onto the base)" ;;
    esac
    issues_refuse "not-on-base" \
      "$landed is not on the base branch $base_name — the commit this closure's evidence names is on a branch the base has not received, so the item is not fixed in the tree; $landing_step, because a closure records a fix the tree carries"
  fi
fi

# The settled state the closure will record (#181, #188). Resolved before the first write, so a profile that
# names no such state refuses while the item is still untouched — the alternative is a comment explaining a
# closure that then does not happen.
settled_role="closeStatus"
# A container's retirement records the state a retirement records: the container's premise — that it still holds
# work — is settled, because every sub-issue of it is closed. It names no commit, so it records no landing (#19).
case "$state_reason" in
  not_planned|container_closed) settled_role="retiredStatus" ;;
esac
settled_status=$(jq -r --arg k "$settled_role" '.roles[$k] // empty' "$profile")
[ -n "$settled_status" ] || issues_die \
  "close: the profile's roles section declares no $settled_role — a closed item would keep the state it carried"

comment=$(printf '%s\n\nEvidence: %s\n' "$reason" "$evidence")
gh issue comment "$number" --body "$comment" >/dev/null || issues_die "close: gh could not comment on #$number"
if [ "$comment_only" -eq 1 ]; then
  # The run finished its work; whether the item is done is a person's decision, and the comment is what
  # carries the reason and the evidence either way (D8).
  if [ "$json" -eq 1 ]; then
    jq -n --argjson issue "$number" --arg reason "$reason" \
      '{closed: false, outcome: "commented", issue: $issue, reason: $reason}'
  else
    printf 'commented on #%s (left open)\n' "$number"
  fi
  exit "$ISSUES_EXIT_OK"
fi

# The settled state is a label, and a closure that leaves the old one behind makes the item read open to every
# query that asks the tracker, whatever `gh issue close` recorded (#181). A person's closure and the loop's
# closure must agree about the state they leave, because a reader cannot tell which path closed an item: the
# loop's own path writes the status first (`tools/loop/labels.sh`), and this one writes it through the same
# `update.sh --status` gate, so the closed vocabulary and the reserved-label refusal apply here unchanged and
# the state the item carried is displaced rather than left beside the new one (#188).
#
# The decision label goes with it for the same reason one step further out: an item that carries it and is
# closed stays in the decision queue (`tools/issues/decisions.sh`, a query over the label) for ever, and the
# ceiling that counts the queue then refuses runs over an item nobody can answer — measured 2026-10-20 on #81,
# closed and still listed (issue #225). An item without the label is untouched, so a closure writes nothing it
# would have to justify. The shaping label leaves beside it for exactly the same reason (capability
# `shaping-inbox`): a closed item in the shaping queue is work the queue claims a person owes and nobody can
# do. `update.sh` implies both removals from the state this call writes; they are named here as well so the
# closure's own write says what it took off, and one label is removed once whatever names it.
separator=$(jq -r '.namespaceSeparator // "/"' "$profile")
decision_role=$(jq -r '.roles.decisionAgent // empty' "$profile")
remove_args=()
if [ -n "$decision_role" ]; then
  decision_label_closed="agent${separator}${decision_role}"
  if printf '%s' "$issue" | jq -e --arg l "$decision_label_closed" \
    '[.labels[]? | if type == "string" then . else .name end] | index($l) != null' >/dev/null 2>&1; then
    remove_args=(--remove-label "$decision_label_closed")
  fi
fi
write_status=0
# The state a closure records is settled, and the state it displaces may be the other settled one (a completed
# fix closed as not to be done, a retired entry closed as fixed): recording a settled state is this verb's own
# purpose, so it names the transition to the guard `update.sh` applies to every routine writer (#684). That same
# write takes the shaping label off (capability `shaping-inbox`), so a closed item never stays in the inbox.
bash "$here/update.sh" "$number" --status "$settled_status" --displace-settled "${remove_args[@]}" \
  --profile "$profile" >&2 || write_status=$?
if [ "$write_status" -ne 0 ]; then
  # The closure did not happen: the item is left open with the state it carried, which is the honest outcome —
  # a half-written item is worse than one a person can still read.
  printf 'close: the settled state was not written, so #%s was left open\n' "$number" >&2
  exit "$write_status"
fi
# The CLI and the API spell the second reason differently: `gh issue close --reason` takes `not planned`,
# while the record keeps the API's `not_planned`. The translation lives here, at the one call site that talks
# to the CLI, because a value the CLI refuses leaves the item open with its settled state already written
# (#195).
case "$state_reason" in
  not_planned|container_closed) cli_reason="not planned" ;;
  *) cli_reason="$state_reason" ;;
esac
gh issue close "$number" --reason "$cli_reason" >/dev/null || issues_die \
  "close: gh could not close #$number — it now carries status/$settled_status, check the tracker"
if [ "$json" -eq 1 ]; then
  jq -n --argjson issue "$number" --arg stateReason "$state_reason" --arg reason "$reason" \
    '{closed: true, outcome: "closed", issue: $issue, stateReason: $stateReason, reason: $reason}'
else
  printf 'closed #%s (%s)\n' "$number" "$state_reason"
fi
exit "$ISSUES_EXIT_OK"
