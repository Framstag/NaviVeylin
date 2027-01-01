#!/usr/bin/env bash
# Create one issue from a structured finding.
#
# The finding arrives as JSON on stdin (or via `--finding <file>`):
#
#   {"sourceId": "129", "title": "§129 …", "class": "bug", "category": "route-and-navigation",
#    "claim": "the first claim, hashed", "anchor": "app/src/main/X.kt:Symbol",
#    "labels": ["class/bug", "category/route-and-navigation", "status/fixed-by", "source/todo-import"],
#    "body": "the text, verbatim"}
#
# The fingerprint is computed over the structured fields and checked against the live tracker; a match
# refuses with exit 4 and names the issue that already exists, unless `--allow-duplicate` says the caller
# means it (the override is recorded in the output). A reserved label in any input is refused with exit 3 —
# no script here can authorise work (design D2, D4).
#
# `class` and `category` are required, and each is filed as a label of its namespace (`class/<value>`,
# `category/<value>`): a finding whose `.labels[]` spells them too is filed once per value, and one whose
# `.labels[]` contradicts them is refused rather than quietly overruled (issue #201).
#
# `--sensor <id>` is the check registry's path into this writer (`sensor-registry-and-metric-issues`,
# D4): the row's id is validated against the registry — the one owner of the `sensor` namespace's values —
# and the label is added; the finding's own `fingerprint` is then the dedup anchor, because for a sensor
# the identity is the *condition* (the failing case, the path, the module) and not the check that reported
# it. Such a finding's body record also carries `occurrence: 1`, the count the reopen path increments.
#
# The shape (`backlog-source-of-truth`, "A finding is filed in one of two shapes"). A finding carries exactly
# one of:
#
#   "cause":     {"file": "app/src/main/X.kt", "line": 84, "case": "create#...", "tests": 1, "failures": 1}
#   "change":    "some-change",
#   "questions": [{"question": "the fork", "decision": "the answer"}]
#
# A cause makes it tier A: the pointer must resolve in the tree and the case is required, because a cause
# without one is a hypothesis. A change makes it tier B: the change directory must exist, the profile's
# `checks.changeReady` must report `ok` for it, and every entry of `questions` must be an **object** carrying its
# question and its decision — a plain string passes a count of the array and records no answer, so an entry that is
# not an object is refused by name (`question-shape`). The answers are
# commented on the item, in the form `answer.sh` writes, before its state label is set. Neither is refused
# with `shape-missing`, both with `shape-ambiguous`. A `--sensor` finding with neither is exempt and says so in
# its body record.
#
# Exit: 0 created, 2 usage/malformed, 3 policy, 4 duplicate.
#
# Usage: create.sh [--finding <file>] [--label <label>]… [--status <value>] [--sensor <id>] [--import]
#                  [--type <name>] [--parent <number>] [--blocked-by <number>]…
#                  [--allow-duplicate] [--json] [--profile <path>]
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/issues/lib.sh
source "$here/lib.sh"

profile_arg=""
json=0
allow_duplicate=0
finding_file="-"
extra_labels=()
extra_status=""
sensor_id=""
import_path=0
# The tracker's own classification (`guidelines/Backlog.md` §3, capability `issue-backlog`, "The tracker's own
# classification is a second axis"): an issue type and the container the item sits under. Neither is a label —
# a type is account-scoped and the parent is an issue — so they travel as CLI flags of their own rather than
# through the vocabulary gate.
type_name=""
parent_number=""
# What must land before this item can be worked (#919): the tracker's own dependency edge, not a line of prose in
# the body. It may arrive on the command line or as `.blockedBy` in the finding, like the type and the parent.
blocked_by=()
while [ $# -gt 0 ]; do
  case "$1" in
    --profile) need_value "$@"; profile_arg="${2:-}"; shift 2 ;;
    --finding) need_value "$@"; finding_file="${2:-}"; shift 2 ;;
    --label) need_value "$@"; extra_labels+=("${2:-}"); shift 2 ;;
    --status) need_value "$@"; extra_status="${2:-}"; shift 2 ;;
    --sensor) need_value "$@"; sensor_id="${2:-}"; shift 2 ;;
    --blocked-by) need_value "$@"; blocked_by+=("${2:-}"); shift 2 ;;
    --import) import_path=1; shift ;;
    --allow-duplicate) allow_duplicate=1; shift ;;
    --json) json=1; shift ;;
    --type) need_value "$@"; type_name="${2:-}"; shift 2 ;;
    --parent) need_value "$@"; parent_number="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,50p' "$0"; exit 0 ;;
    *) issues_die "create: unknown argument $1" ;;
  esac
done

issues_resolve "$profile_arg"
profile="$ISSUES_PROFILE"
separator=$(issues_profile_value namespaceSeparator)
# The profile's unshaped class (`backlog-source-of-truth`, the shape requirement): a class that names an idea — a
# thing worth doing that nobody has yet decided *how* to do. Empty is a project with no such class, and the
# two-shape rule stands unchanged there.
unshaped_class=$(issues_profile_value roles.unshapedClass 2>/dev/null | head -1)

issues_preflight "$profile"

if [ "$finding_file" = "-" ]; then
  finding=$(cat)
else
  [ -f "$finding_file" ] || issues_die "create: no such finding file: $finding_file"
  finding=$(cat "$finding_file")
fi
[ -n "$finding" ] || issues_die "create: no finding on stdin — pass the JSON finding or --finding <file>"
printf '%s' "$finding" | jq -e . >/dev/null 2>&1 || issues_die "create: the finding is not valid JSON"

title=$(jq -r '.title // empty' <<< "$finding")
clazz=$(jq -r '.class // empty' <<< "$finding")
category=$(jq -r '.category // empty' <<< "$finding")
claim=$(jq -r '.claim // .title // empty' <<< "$finding")
anchor=$(jq -r '.anchor // ""' <<< "$finding")
body=$(jq -r '.body // ""' <<< "$finding")
source_id=$(jq -r '.sourceId // ""' <<< "$finding")
# The finding may name its type and its container in its own JSON as well as on the command line: a filing path that
# builds a finding from a template states them where the rest of the finding is stated. The flag wins, and a
# contradiction is not resolved silently.
[ -n "$type_name" ] || type_name=$(jq -r '.type // ""' <<< "$finding")
[ -n "$parent_number" ] || parent_number=$(jq -r '.parent // ""' <<< "$finding")
# The payload's `blockedBy` is one number or a list, so a template may state the order its predecessor gave it
# without a second flag; the flags add to it, and the set is deduplicated below.
if [ "${#blocked_by[@]}" -eq 0 ]; then
  while IFS= read -r blocker; do
    [ -n "$blocker" ] && blocked_by+=("$blocker")
  done < <(jq -r 'if has("blockedBy") then (.blockedBy | if type == "array" then .[] else . end) else empty end' <<< "$finding" 2>/dev/null)
fi
case "${parent_number:-}" in
  ''|*[!0-9]*) [ -z "$parent_number" ] || issues_die "create: --parent takes an issue number, not '$parent_number'" ;;
esac
if [ "${#blocked_by[@]}" -gt 0 ]; then
  unique_blockers=()
  for blocker in "${blocked_by[@]}"; do
    case "$blocker" in
      ''|*[!0-9]*) issues_die "create: --blocked-by takes an issue number, not '$blocker'" ;;
    esac
    [ "$blocker" = "${parent_number:-}" ] &&
      issues_die "create: an item cannot be blocked by its own parent (#$blocker) — the parent holds it, it does not precede it"
    printf '%s\n' "${unique_blockers[@]+${unique_blockers[@]}}" | grep -qxF "$blocker" && continue
    unique_blockers+=("$blocker")
  done
  blocked_by=("${unique_blockers[@]}")
fi
case "${type_name:-}" in
  '') ;;
  *[[:space:]]*) issues_die "create: --type takes one type name, not '$type_name'" ;;
esac

[ -n "$title" ] || issues_die "create: the finding has no title"
[ -n "$clazz" ] || issues_die "create: the finding has no class"
[ -n "$category" ] || issues_die "create: the finding has no category"

# A container's child carries a type of its own (#911, `guidelines/Backlog.md` §3): the tracker groups a
# container's sub-issues by type, so an untyped child does not appear under it at all. The daily metadata pass
# reports that shape after the fact; this refusal stops the writer creating it, before any write. Only a parent
# the tracker answers as the profile's container type is in scope, and an unreadable parent stays out of scope
# rather than reading as a container — `gh` itself refuses a parent it cannot resolve.
container_type=$(jq -r '.roles.containerType // empty' "$profile" 2>/dev/null)
if [ -n "$parent_number" ] && [ -z "$type_name" ] && [ -n "$container_type" ]; then
  parent_type=$(issues_issue_type "$parent_number")
  if [ "$parent_type" = "$container_type" ]; then
    issues_refuse "child-untyped" \
      "the parent #$parent_number is a '$parent_type' container, and a container's child must carry a type of its own — pass --type <name>; nothing was written"
  fi
fi

# ── the shape (`backlog-source-of-truth`, "A finding is filed in one of two shapes") ──────────────────────────
#
# A worker that may not ask can only be handed an item that leaves it nothing to decide, so the filing path
# refuses a finding that states neither of the two ways work arrives here:
#
#   tier A  a `cause` — the file:line of the mechanism, the case that exercises it, and the tallies it reported;
#   tier B  a `change` — the OpenSpec change the work will be done as, which must pass the project's readiness
#           check and whose answered questions travel onto the item.
#
# Both is a refusal too: a proven fix and a planned change are different work, and which one the item is worked as
# is not a decision this writer may take silently. The check registry's path (`--sensor <id>`) is the one caller
# whose cause is the failing case the registry already names, and it records that exemption on the item rather
# than leaving the shape question unanswered (design D4).
cause=$(jq -c 'if has("cause") then .cause else empty end' <<< "$finding")
change=$(jq -r 'if has("change") then (.change // "") else "" end' <<< "$finding")
questions=$(jq -c 'if has("questions") then .questions else empty end' <<< "$finding")

cause_type=$(jq -r 'if has("cause") then (.cause | type) else "absent" end' <<< "$finding")
change_type=$(jq -r 'if has("change") then (.change | type) else "absent" end' <<< "$finding")
[ "$cause_type" = "absent" ] || [ "$cause_type" = "object" ] ||
  issues_die "create: the finding's cause is a $cause_type — it must be an object with file, line and case"
[ "$change_type" = "absent" ] || [ "$change_type" = "string" ] ||
  issues_die "create: the finding's change is a $change_type — it must be the change's name"

shape=""
exempt_reason=""
if [ -n "$sensor_id" ] && [ "$cause_type" = "absent" ] && [ -z "$change" ]; then
  shape="exempt"; exempt_reason="sensor ${sensor_id}"
elif [ "$import_path" -eq 1 ] && [ "$cause_type" = "absent" ] && [ -z "$change" ]; then
  # The reconciler's findings are historical records — a source adapter's reading of a record that predates the
  # shapes — so the exemption is declared here too, and the item says who filed it (design D4).
  [ -n "$source_id" ] || issues_die "create: --import needs the finding's sourceId — an imported item with no source identity is not reconcilable"
  shape="exempt"; exempt_reason="import ${source_id}"
elif [ -n "$unshaped_class" ] && [ "$clazz" = "$unshaped_class" ] && [ "$cause_type" = "absent" ] && [ -z "$change" ]; then
  # An unshaped class names an idea, not work: it states neither a cause nor a change, so the item records the
  # exemption instead of claiming a shape it does not have.
  shape="exempt"; exempt_reason="unshaped class ${clazz}"
elif [ "$cause_type" != "absent" ] && [ -n "$change" ]; then
  issues_refuse "shape-ambiguous" \
    "the finding carries both a cause and a change — a proven fix and a planned change are different work, and the item may carry only the one it will be worked as; drop one of them"
elif [ "$cause_type" != "absent" ]; then
  shape="a"
elif [ -n "$change" ]; then
  shape="b"
else
  issues_refuse "shape-missing" \
    "the finding names no shape — carry a cause (file, line and the case that exercises it) for work whose fix is proven, or a change (the OpenSpec change it will be worked as, with its answered questions) for work that needs a plan; nothing was written"
fi

# A body the tooling accepts must cite something that resolves. A finding is written once and read many times,
# and an unresolvable citation costs the item a reader before anyone decides whether it is work — which is what
# happened to #181, #182, #184 and #185 (#189). Since #281 the pre-screen no longer excludes an item for a
# citation: it reports the token in the record and queues the item, so this is the check's *only* remaining
# citation refusal. Only the shape the author can repair mechanically is refused here: a token that names its
# own directory twice, whose collapsed form is a tracked path. Everything else stays the repair path's business
# (`tools/issues/resolve-stale.sh`), because a body may legitimately cite something the change itself creates.
ISSUES_CITATION_ROOT="${ISSUES_CITATION_ROOT:-$ISSUES_ROOT}"
export ISSUES_CITATION_ROOT
if [ -z "${ISSUES_CITATION_INDEX:-}" ]; then
  ISSUES_CITATION_INDEX=$(mktemp 2>/dev/null) || ISSUES_CITATION_INDEX=""
  export ISSUES_CITATION_INDEX
  if [ -n "$ISSUES_CITATION_INDEX" ]; then
    trap 'rm -f "$ISSUES_CITATION_INDEX"' EXIT
    issues_citation_index_build "$ISSUES_CITATION_ROOT" "$ISSUES_CITATION_INDEX" || true
  fi
fi
while IFS= read -r cited; do
  [ -n "$cited" ] || continue
  [ "$(issues_citation_class "$cited")" = "absent" ] || continue
  collapsed=$(issues_citation_collapsed "$cited")
  [ -n "$collapsed" ] || continue
  [ "$(issues_citation_class "$collapsed")" != "absent" ] || continue
  issues_die "create: the finding cites '$cited' — the repository's path is '$collapsed' (the citation repeats its own directory); fix the payload and file again, nothing was written"
done < <(issues_citations_of "$title
$body")

# ── the shape's own validation, now that the citation index exists ──────────────────────────────────────
#
# A cause is a pointer and a case: the pointer resolves through the same rule the body above passes, so this adds
# no second definition of "a path that resolves", and the line it names is inside the file the tree holds. The
# tallies are recorded rather than required — a cause whose red case has not run is still a cause, but a cause
# with no case is a hypothesis (design D3).
cause_file=""
if [ "$shape" = "a" ]; then
  cause_file=$(jq -r '.file // empty' <<< "$cause")
  cause_line=$(jq -r '.line // empty' <<< "$cause")
  cause_case=$(jq -r '.case // empty' <<< "$cause")
  if [ -z "$cause_file" ] || [ -z "$cause_line" ]; then
    issues_refuse "cause-unresolved" \
      "the cause names no file:line — a cause without its pointer cannot be checked in the tree today, which is the loop's first gate"
  fi
  case "$cause_line" in
    ''|*[!0-9]*) issues_refuse "cause-unresolved" "the cause's line '$cause_line' is not a line number";;
  esac
  if [ -z "$cause_case" ]; then
    issues_refuse "cause-without-case" \
      "the cause names no case — a cause with no red case that exercises it is a hypothesis, and the case is the only thing that tells the two apart"
  fi
  resolved=$(issues_citation_resolve "$cause_file")
  if [ -z "$resolved" ]; then
    issues_refuse "cause-unresolved" \
      "the cause cites '$cause_file' and no path in the tree resolves it; fix the pointer and file again, nothing was written"
  fi
  cause_lines=$(wc -l < "${ISSUES_CITATION_ROOT:-$ISSUES_ROOT}/$resolved" 2>/dev/null | tr -d ' ')
  if [ -n "$cause_lines" ] && [ "$cause_line" -gt "$cause_lines" ]; then
    issues_refuse "cause-unresolved" \
      "the cause cites '$resolved:$cause_line' but the tree's file has $cause_lines line(s)"
  fi
fi

# A change is a directory the tree holds, a readiness check the profile names, and the answers to the forks the
# change leaves: a name nobody can open is a plan nobody wrote, and an item that arrives with `recorded: none`
# hands the worker back the fork the shape exists to settle. The refusal below also states the field the change
# carries its item in (issue #931): the scaffolder this tree pins writes no such option, so the person who files the
# change writes it, and the message that sends them to create the directory is the one place they read that.
change_dir=""
if [ "$shape" = "b" ]; then
  change_dir="$(issues_changes_dir)/$change"
  if [ ! -d "$change_dir" ]; then
    issues_refuse "change-not-found" \
      "no change directory at $change_dir — a change name no tree holds is a plan nobody wrote; create it with 'openspec new change $change' and declare the item it answers in the created change's .openspec.yaml — 'x-issue: <number>', or 'x-issue: none' when no tracker item is owed, because the file the hygiene check reads is where the tree states it"
  fi
  gate_key="checks.changeReady"
  gate=$(issues_profile_value "$gate_key" 2>/dev/null | head -1)
  if [ -z "$gate" ]; then
    issues_refuse "gate-not-configured" \
      "the profile declares no $gate_key — an empty value says this project has no readiness check, so a tier-B finding cannot be filed here; file it with a cause instead"
  fi
  case "$gate" in
    /*) gate_path="$gate" ;;
    *)  gate_path="$ISSUES_ROOT/$gate" ;;
  esac
  if [ ! -f "$gate_path" ]; then
    issues_refuse "gate-not-configured" \
      "$gate_key names $gate, and no file is there — a gate this writer cannot reach is a gate it must not pretend to have run"
  fi
  gate_out=$(bash "$gate_path" "$change_dir" 2>&1)
  gate_status=$?
  verdict=$(printf '%s\n' "$gate_out" | grep -m1 '^LOOP-CHANGE-READY:' || true)
  if [ "$gate_status" -ne 0 ] || [ -z "$verdict" ] || [ "${verdict##*: }" != "ok" ]; then
    issues_refuse "change-not-ready" \
      "the change '$change' is not ready to be worked unattended: ${verdict:-the check at $gate printed no verdict line} — shape the change first (openspec/changes/$change), then file it"
  fi
  # The count is of **answered object entries** and never of the array: a string entry passes a length count and
  # `.decision` on a string is a jq error rather than an empty value, so the two guards a count alone feeds are
  # both defeated by the shape of the values rather than by their absence (issue #1427).
  question_shape=$(jq -r '[(.questions // [])[] | select(type != "object")] | length' <<< "$finding" 2>/dev/null || printf '0')
  case "$question_shape" in ''|*[!0-9]*) question_shape=0 ;; esac
  if [ "$question_shape" -ne 0 ]; then
    offenders=$(jq -r '[(.questions // [])[] | select(type != "object") | tostring] | join("; ")' <<< "$finding" 2>/dev/null || true)
    issues_refuse "question-shape" \
      "the tier-B finding carries $question_shape question entry/entries that are not objects: ${offenders:-(unnamed)} — each entry is an object holding the fork and the answer it was given, {\"question\": \"the fork\", \"decision\": \"the answer\"}, because a plain string passes a count of the array and records no decision at all"
  fi
  missing=$(jq -r '[.questions[]? | select(type == "object") | select((.decision // "") == "") | (.question // "(unnamed)")] | join("; ")' <<< "$finding" 2>/dev/null || true)
  if [ -n "$missing" ]; then
    issues_refuse "decision-missing" \
      "the tier-B finding carries a question with no decision: $missing"
  fi
  question_count=$(jq -r '[.questions[]? | select(type == "object") | select((.decision // "") != "")] | length' <<< "$finding" 2>/dev/null || printf '0')
  case "$question_count" in ''|*[!0-9]*) question_count=0 ;; esac
  if [ "$question_count" -eq 0 ]; then
    issues_refuse "decision-missing" \
      "the tier-B finding carries no questions — a worker that reads 'recorded: none' re-derives the fork the item was supposed to hand it; carry the questions the change left open with their answers"
  fi
fi

# Every route a label can arrive through — the finding's own array, --label and --status — lands in
# `labels` before the single guarded check below, so guarding one flag is never the invariant (design D2).
labels=()
while IFS= read -r label; do
  [ -n "$label" ] && labels+=("$label")
done < <(jq -r '.labels[]?' <<< "$finding")
for label in "${extra_labels[@]}"; do
  labels+=("$label")
done
if [ -n "$extra_status" ]; then
  labels+=("status${separator}${extra_status}")
fi

# The finding's `class` and `category` are not decoration: this script refuses a finding that omits either, so
# both reach the tracker as labels (#201 — #199 and #200 were filed from findings that carried both fields and
# arrived with `labels: []`, invisible to every selector). They join the set after every other route and an
# exact duplicate is dropped, so a caller that already spells them in `.labels[]` (the sensor path does) files
# one label per value, while a contradiction survives the dedup and is the namespace-uniqueness refusal below
# rather than a silent override of what the caller wrote. They go through the same vocabulary gate as any
# other label, so a misspelt class is refused instead of dropped.
labels+=("class${separator}${clazz}" "category${separator}${category}")
declare -A seen_label=()
merged_labels=()
for label in "${labels[@]}"; do
  [ -n "$label" ] || continue
  [ -z "${seen_label[$label]:-}" ] || continue
  seen_label[$label]=1
  merged_labels+=("$label")
done
labels=("${merged_labels[@]}")

# The ownership label a sensor files under. Its vocabulary is the registry's, not the profile's list: the
# namespace is *declared* in the profile and its values are the rows (design D9/D12), so an id the registry
# does not declare is refused with the same reason a value outside any vocabulary gets, and no label is
# created by a typo.
sensor_label=""
if [ -n "$sensor_id" ]; then
  sensor_label=$(issues_sensor_label "$sensor_id")
  [ -n "$sensor_label" ] || issues_refuse "label-opaque" \
    "sensor/$sensor_id is not a declared check — the registry declares: $(issues_sensor_ids | tr '\n' ' ')"
  labels+=("$sensor_label")
fi

if [ "${#labels[@]}" -gt 0 ]; then
  gate_labels=()
  for label in "${labels[@]}"; do
    # the ownership label is validated above, against its own vocabulary, so it is not handed to the
    # profile's gate — which knows the namespace but not the registry's values
    [ -n "$sensor_label" ] && [ "$label" = "$sensor_label" ] && continue
    gate_labels+=("$label")
  done
  if [ "${#gate_labels[@]}" -gt 0 ]; then
    issues_check_labels "$profile" "${gate_labels[@]}"
  fi
fi

# A created item carries no band: the pair is the label *and* the body's marker, and the body a create writes
# is the finding's — it holds no marker for the pass to agree with, so any band label named here would be the
# drift by construction. The metadata pass writes the pair, and nothing else may write half of it
# (`lib.sh`, "the band pair"; issue #671).
issues_band_pair_gate "$profile" "" "${labels[@]}" --

# One namespace, one value. A merged set names two values of one namespace exactly when two labels share the
# prefix before the separator — and every label here has passed the vocabulary gate, so that prefix is a
# declared namespace. At filing time there is nothing to displace, so the rule is a refusal, not the
# replacement `update.sh` performs for the state namespace; naming two values is a contradictory request and
# exits 2 with a reason naming both, before any `gh issue create` (`issue-backlog`, "Labels carry the item's
# kind, area, state and provenance").
declare -A seen_namespace=()
for label in "${labels[@]}"; do
  namespace="${label%%${separator}*}"
  previous="${seen_namespace[$namespace]:-}"
  if [ -n "$previous" ] && [ "$previous" != "$label" ]; then
    issues_die "create: $previous and $label name two values of one namespace — an item carries one value per namespace"
  fi
  seen_namespace[$namespace]="$label"
done

# The dedup anchor: a sensor's condition fingerprint when the finding carries one, and the digest of the
# structured fields otherwise (`sensor-registry-and-metric-issues`, D4).
fingerprint=$(jq -r '.fingerprint // empty' <<< "$finding")
if [ -z "$fingerprint" ]; then
  fingerprint=$(issues_core Fingerprint "class=$clazz" "category=$category" "claim=$claim" "anchor=$anchor")
fi
[ -n "$fingerprint" ] || issues_die "create: could not compute a fingerprint"

existing=$(issues_issue_list)
# A sensor's identity is the condition *inside its row*: the row owns its label and its issue set (design D7),
# so another row's item carrying the same fingerprint fields is not this finding's duplicate. Rows whose
# fields name the same values (two metrics of one package, two pipeline counts with one scope) would otherwise
# meet each other's item here and be refused as a duplicate the row-scoped read never showed them.
if [ -n "$sensor_label" ]; then
  existing=$(printf '%s' "$existing" | jq -c --arg label "$sensor_label" \
    '[.[]? | select(([(.labels // [])[]? | (.name // .)] | index($label)) != null)]')
fi
match=$(printf '%s' "$existing" | issues_core Fingerprint --match "$fingerprint")
if [ -n "$match" ] && [ "$allow_duplicate" -eq 0 ]; then
  if [ "$json" -eq 1 ]; then
    jq -n --argjson issue "$match" --arg fingerprint "$fingerprint" \
      '{created: false, outcome: "duplicate", issue: $issue, fingerprint: $fingerprint, overridden: false}'
  else
    printf 'duplicate of #%s — fingerprint %s already exists; pass --allow-duplicate to file anyway\n' \
      "$match" "$fingerprint"
  fi
  exit "$ISSUES_EXIT_DUPLICATE"
fi
overridden=false
[ -n "$match" ] && overridden=true

new_body="$body"
if [ -n "$source_id" ]; then
  new_body="${new_body}"$'\n'"<!-- nvid: ${source_id} -->"
fi
new_body="${new_body}"$'\n'"<!-- fingerprint: ${fingerprint} -->"
if [ -n "$sensor_label" ]; then
  # The recurrence count starts here, and the reopen path increments it: one writer, one home.
  new_body="${new_body}"$'\n'"<!-- occurrence: 1 -->"
fi
# The shape, recorded through the one writer the body record has (`issues_body_set`), so the key a reader looks
# for cannot be spelled differently here. A sensor finding carries neither tier: it names what exempted it,
# beside the occurrence count, rather than leaving the shape question unanswered (design D4).
case "$shape" in
  a|b) new_body=$(issues_body_set "$new_body" tier "$shape") ;;
  exempt) new_body=$(issues_body_set "$new_body" exempt "$exempt_reason") ;;
esac
if [ "$shape" = "b" ]; then
  new_body=$(issues_body_set "$new_body" change "$change")
fi

# The state label is the item's mode, and a tier-B item's answers are recorded before the mode moves
# (`decision-queue`, "the answer is recorded before the state changes"): the create call carries every other
# label, the answers are commented next, and only then is the state set. An item whose state said `open` before
# its answers were on it would be a worker's package claiming a decision nobody had written yet.
create_labels=()
held_labels=()
for label in "${labels[@]}"; do
  if [ "$shape" = "b" ] && [ "${label%%${separator}*}" = "status" ]; then
    held_labels+=("$label")
  else
    create_labels+=("$label")
  fi
done

# The type is checked against what the account declares, *before* anything is filed. `gh --type` validates the
# name too and does it after the item exists — measured 2026-11-12: `gh issue create --type Bogus` filed issue
# #874 and then printed `type "Bogus" not found; available types: Task, Bug, Feature`. A typo must not leave an
# untyped item behind, so the refusal happens here and writes nothing. An unreadable tracker is not an empty list
# of types (`Backlog.md` I17): the seam's own status is passed through rather than read as a refusal.
if [ -n "$type_name" ]; then
  declared_types=$(issues_declared_types) || exit $?
  if ! printf '%s\n' "$declared_types" | grep -qxF "$type_name"; then
    issues_refuse "type-opaque" \
      "the tracker declares no issue type '$type_name' — it declares: $(printf '%s' "$declared_types" | tr '\n' ' ' | sed 's/ $//'); nothing was written"
  fi
fi

args=(issue create --title "$title" --body "$new_body")
for label in "${create_labels[@]}"; do
  args+=(--label "$label")
done
# The type is the tracker's field, and the check above is what refuses a name the account does not declare: `gh`
# answers `type "X" not found; available types: …` but only **after** it has filed the item (measured 2026-11-12,
# issue #874), so `gh`'s own refusal cannot be the guard. What is written here is the name the reader checked.
[ -z "$type_name" ] || args+=(--type "$type_name")
[ -z "$parent_number" ] || args+=(--parent "$parent_number")

# The dependency edges are written after the item exists, because the mutation takes the two node ids and one of
# them is the item's own. Every predecessor's handle is read **before** the filing: an issue number the tracker does
# not hold is refused with nothing written, and the one failure that cannot be prevented — a mutation that fails
# after the item was filed — is reported with the item's number, because the item exists and its edge does not.
blocker_ids=()
if [ "${#blocked_by[@]}" -gt 0 ]; then
  for blocker in "${blocked_by[@]}"; do
    blocker_id=$(issues_issue_node_id "$blocker") || true
    [ -n "$blocker_id" ] ||
      issues_die "create: #$blocker does not exist on the tracker — a dependency on an issue nobody filed would block nothing; nothing was written"
    blocker_ids+=("$blocker_id")
  done
fi

url=$(gh "${args[@]}") || exit $?
number="${url##*/}"

# The parent link is read back: `gh issue create --parent` is the tracker's own flag, and a link that did
# not land leaves an item that looks like no child of any container — the empty-epic shape the metadata pass can
# only report later. When the flag was named and the read-back does not show the parent, one `gh issue edit`
# repairs it; if the link is still absent the filing is reported as half-written, with the item's number, before
# the caller can call it filed.
if [ -n "$parent_number" ]; then
  linked=$(issues_issue_parent "$number")
  if [ "$linked" != "$parent_number" ]; then
    if ! gh issue edit "$number" --parent "$parent_number" >/dev/null 2>&1; then
      :
    fi
    linked=$(issues_issue_parent "$number")
    if [ "$linked" != "$parent_number" ]; then
      printf 'create: #%s was filed but its parent #%s link did not land — add it with `tools/issues/update.sh %s --parent %s`\n' \
        "$number" "$parent_number" "$number" "$parent_number" >&2
      exit 1
    fi
  fi
fi

if [ "${#blocker_ids[@]}" -gt 0 ]; then
  new_id=$(issues_issue_node_id "$number") || true
  if [ -z "$new_id" ]; then
    printf 'create: #%s was filed but its own handle could not be read, so the dependency on %s was not written — add it in the tracker\n' \
      "$number" "${blocked_by[*]}" >&2
    exit 1
  fi
  edge_index=0
  for blocker_id in "${blocker_ids[@]}"; do
    if ! issues_blocked_by_add "$new_id" "$blocker_id"; then
      printf 'create: #%s was filed but blockedBy #%s could not be written — add the edge in the tracker\n' \
        "$number" "${blocked_by[$edge_index]}" >&2
      exit 1
    fi
    edge_index=$((edge_index + 1))
  done
fi

if [ "$shape" = "b" ]; then
  decisions=0
  while IFS=$'\t' read -r asked answered; do
    [ -n "$asked" ] || continue
    # The two halves of the form `tools/issues/answer.sh` writes and `WorkPackage.java` reads, read from the one home
    # `tools/issues/lib.sh` declares for them (issue #859): the `Decision:` line is the marker that makes a comment an
    # answer, and the marker under it names the question it settles (#196). #845 gave the shape that home and this path
    # went on spelling both halves out, so a mutation of either constant moved nothing here.
    asked=${asked//>/}
    comment="${ISSUES_ANSWER_PREFIX}${answered}"$'\n'"${ISSUES_ANSWER_MARKER}${asked} -->"
    gh issue comment "$number" --body "$comment" >/dev/null || exit $?
    decisions=$((decisions + 1))
  done < <(jq -r '.questions[]? | [(.question // ""), (.decision // "")] | @tsv' <<< "$finding")
  for label in "${held_labels[@]}"; do
    gh issue edit "$number" --add-label "$label" >/dev/null || exit $?
  done
fi

case "$shape" in
  a) shape_line="filed as tier a — the cause ${cause_file}:${cause_line} and the case '$cause_case'" ;;
  b) shape_line="filed as tier b — the change '$change', ${decisions} recorded decision(s)" ;;
  *) shape_line="filed as an exempt finding — exempt from the shape: ${exempt_reason}" ;;
esac

if [ "$json" -eq 1 ]; then
  label_json=$(if [ "${#labels[@]}" -gt 0 ]; then printf '%s\n' "${labels[@]}"; fi | jq -R . | jq -s .)
  blocked_json=$(if [ "${#blocked_by[@]}" -gt 0 ]; then printf '%s\n' "${blocked_by[@]}"; fi | jq -R . | jq -s 'map(tonumber? // .)')
  jq -n --arg title "$title" --arg fingerprint "$fingerprint" \
        --argjson labels "$label_json" --argjson overridden "$overridden" \
        --arg number "$number" --arg shape "$shape" --arg change "$change" \
        --argjson blockedBy "$blocked_json" \
        --arg cause "${cause_file}${cause_file:+:}${cause_line:-}" \
        --argjson decisions "${decisions:-0}" \
        '{created: true, outcome: "created", number: ($number | tonumber? // $number), title: $title,
          labels: $labels, fingerprint: $fingerprint, overrideRecorded: $overridden,
          shape: $shape, change: (if $change == "" then null else $change end),
          cause: (if $cause == "" then null else $cause end), decisions: $decisions,
          blockedBy: $blockedBy}'
else
  if [ "$overridden" = true ]; then
    printf 'note: --allow-duplicate overrides an existing fingerprint (%s)\n' "$fingerprint"
  fi
  printf '%s\n' "$url"
  printf '%s\n' "$shape_line"
  [ "${#blocked_by[@]}" -eq 0 ] || printf 'blocked by %s\n' "$(printf '#%s ' "${blocked_by[@]}")"
fi
exit "$ISSUES_EXIT_OK"
