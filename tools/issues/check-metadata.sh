#!/usr/bin/env bash
# check-metadata.sh — the per-item invariants, as a command.
#
# Seven things can be true of an issue, and a hand edit can break any of them: the band label is inside the
# vocabulary, an issue carries at most one band, the marker and the label are both there, they agree with each
# other, an item whose body keeps a settled state of its own carries a settled state label (#683), an item
# sitting under a container of the profile's `roles.containerType` carries an issue type of its own (#911), and an
# open container has at least one issue naming it as parent. This script asserts all seven (`issue-metadata-loop`,
# D1/D7), plus the two things that make the pass safe: the marker's score is inside the model's range, and the
# pass never wrote the automation opt-in.
#
# Beside those it reports a **census**: every open item carrying no issue type, named in human mode and under one
# `--json` field, and never in the exit status — the tracker's shape is measured, an item is not refused for
# lacking the field (`issue-type-census`, D1).
#
# Three modes:
#
#   (no argument)        the token-free self-check, and the one CI runs: the profile's bands are total and
#                        well formed, the marker grammar has one home, neither write path can name or pass a
#                        reserved label, and the census is wired — the committed untyped fixture is named, so a
#                        report that stopped firing is caught here rather than reading as a quiet tracker. No
#                        network, no token, no tracker.
#   --live               read the tracker through `gh issue list --state all` (needs a token) and check the
#                        per-issue invariants on every issue — the type axis included, which is why the read
#                        names `issueType` and `parent`, and the census included, which is why it names `state`
#                        too (a closed item is not the open backlog's shape). One call. Its unattended caller is
#                        the sensors pipeline's `metadata-invariant` row (`guidelines/BacklogTooling.md` §9, issue
#                        #292); run by hand it is `helper/backlog-pass.sh`.
#   --issues <file>      the same per-issue checks over a JSON array — what the offline cases and this
#                        script's own selftest drive.
#
# Exit: 0 every check passed, 1 a violation was found (each named on stdout), 2 usage or unusable input.
#
# Usage: check-metadata.sh [--live | --issues <file>] [--write-log <file>] [--json] [--profile <path>]
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/issues/lib.sh
source "$here/lib.sh"

mode="self"
issues_file=""
write_log=""
json=0
profile_arg=""
while [ $# -gt 0 ]; do
  case "$1" in
    --live) mode="live"; shift ;;
    --issues) need_value "$@"; mode="issues"; issues_file="${2:-}"; shift 2 ;;
    --write-log) need_value "$@"; write_log="${2:-}"; shift 2 ;;
    --json) json=1; shift ;;
    --profile) need_value "$@"; profile_arg="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,33p' "$0"; exit 0 ;;
    *) issues_die "check-metadata: unknown argument $1" ;;
  esac
done

issues_resolve "$profile_arg"
profile="$ISSUES_PROFILE"
root="$ISSUES_ROOT"

violations=""
found=0
checked=0
checked_labels=0
untyped=""
untyped_count=0

violate() { # violate <issue> <code> <detail>
  local issue="$1" code="$2" detail="$3"
  violations+="${issue}	${code}	${detail}"$'\n'
  found=$((found + 1))
}

report() {
  if [ "$json" -eq 1 ]; then
    local rows census
    rows=$(printf '%s' "$violations" | grep -v '^$' | awk -F'\t' \
      '{printf "%s{\"issue\":\"%s\",\"code\":\"%s\",\"detail\":\"%s\"}", (NR > 1 ? "," : ""), $1, $2, $3}')
    census=$(printf '%s' "$untyped" | grep -v '^$' | paste -sd, -)
    printf '{"checked":%s,"violations":[%s],"untyped":[%s]}\n' "$checked" "$rows" "$census"
  else
    printf '%s' "$violations" | grep -v '^$' | awk -F'\t' '{printf "#%s %s: %s\n", $1, $2, $3}'
    printf '%s' "$untyped" | grep -v '^$' | awk '{printf "#%s untyped: carries no issue type\n", $1}'
    printf 'check-metadata: %s issue(s) checked · %s violation(s) · %s untyped\n' "$checked" "$found" "$untyped_count"
  fi
  [ "$found" -eq 0 ] || exit 1
  exit "$ISSUES_EXIT_OK"
}

# ── the mechanical half: the bands are total and well formed, and one script owns their spelling ──────

band_edges=$(issues_core Bands edges --profile "$profile") || issues_die "check-metadata: the profile's bands do not parse"
band_range=$(issues_core Bands range --profile "$profile") || issues_die "check-metadata: the profile's scoring table does not parse"
band_ids=$(printf '%s\n' "$band_edges" | awk '{print $1}')
range_min=${band_range%% *}
range_max=${band_range##* }
namespace=$(jq -r '.bands.namespace' "$profile")
separator=$(issues_profile_value namespaceSeparator)

profile_problems=$(issues_core Profile "$profile" problems 2>&1)
[ -z "$profile_problems" ] || violate "profile" "bands-malformed" "$(printf '%s' "$profile_problems" | paste -sd'; ' -)"

# The pass must never write the automation opt-in, and must not even name it (the label is written by the
# reserved-label refusal in update.sh, so naming it in a pass would be the first step to passing it).
for script in prioritise.sh classify.sh; do
  [ -f "$root/tools/issues/$script" ] || continue
  if grep -q "$(issues_core Profile "$profile" reservedLabels | head -1)" "$root/tools/issues/$script"; then
    violate "$script" "names-the-reserved-label" "$(issues_core Profile "$profile" reservedLabels | head -1)"
  fi
done

# The marker grammar has one home. The positive half: the writer reads and writes it through lib.sh's
# helpers. The negative half: no engine script spells the opening delimiter out in code — the scan searches
# for the constant's *value* (so this checker does not spell it either), a comment may name it, and the
# self-tests and the fixtures carry it as data, so only the engine's code lines count.
if [ -f "$root/tools/issues/prioritise.sh" ] &&
   ! grep -q 'issues_prio_marker\|issues_prio_field\|ISSUES_PRIO_MARKER' "$root/tools/issues/prioritise.sh"; then
  violate "prioritise.sh" "marker-grammar-not-shared" "does not write the marker through lib.sh"
fi
spelled=$(grep -n -- "$ISSUES_PRIO_MARKER_OPEN" "$root"/tools/issues/*.sh 2>/dev/null |
  grep -v 'lib\.sh:' | grep -v -- '-selftest\.sh:' | grep -vE ':[0-9]+:[[:space:]]*#' || true)
[ -z "$spelled" ] || violate "engine" "marker-grammar-duplicated" "$(printf '%s' "$spelled" | paste -sd'; ' -)"

if [ -n "$write_log" ]; then
  [ -f "$write_log" ] || issues_die "check-metadata: no such write log: $write_log"
  opt_in=$(issues_core Profile "$profile" reservedLabels | head -1)
  if grep -q -- "$opt_in" "$write_log"; then
    violate "write-log" "wrote-the-opt-in" "$(grep -m1 -- "$opt_in" "$write_log")"
  fi
  checked_labels=$((checked_labels + 1))
fi

# The census's wiring, in the mode CI runs: the same per-issue half a tracker goes through names the committed
# untyped fixture, and its typed neighbour stays silent (that direction is the case's, in
# `tests/check-metadata-selftest.sh`). A report that stopped firing would otherwise read as a quiet tracker.
if [ "$mode" = "self" ]; then
  census_fixtures="$root/tools/issues/tests/fixtures/metadata"
  if census_probe=$(bash "$0" --issues "$census_fixtures/untyped-item.json" 2>&1) &&
     printf '%s\n' "$census_probe" | grep -q '#[0-9][0-9]* untyped:'; then
    :
  else
    violate "census" "not-wired" "the untyped fixture is not named by the report"
  fi
  if container_probe=$(bash "$0" --issues "$census_fixtures/container-empty.json" 2>&1); then
    violate "container" "not-wired" "the empty-container fixture is not reported"
  elif ! printf '%s\n' "$container_probe" | grep -q '#[0-9][0-9]* container-no-children'; then
    violate "container" "not-wired" "the empty-container fixture is not named by the report"
  fi
  report
fi

# ── the per-issue half: the label and the marker, whether they agree, and the settled pair ──────────────

if [ "$mode" = "live" ]; then
  # The live read is the whole set (#1096): the tracker's own count plus one, and a read that comes back that full
  # is refused. A fixed 400 answered "consistent" over 400 of 739, so a container whose children were older than
  # the window read as an empty container — the shape this check exists to catch (#911).
  live_window=$(issues_set_window all)
  issues_json=$(gh issue list --state all --limit "$live_window" --json number,title,labels,body,issueType,parent,state 2>/dev/null) ||
    issues_die "check-metadata: gh could not read the tracker (--live needs a token)"
  issues_set_covered "$((live_window - 1))" "$live_window" "$(printf '%s' "$issues_json" | jq 'length' 2>/dev/null)"
elif [ "$mode" = "issues" ]; then
  [ -f "$issues_file" ] || issues_die "check-metadata: no such issue file: $issues_file"
  issues_json=$(cat "$issues_file")
  printf '%s' "$issues_json" | jq -e . >/dev/null 2>&1 ||
    issues_die "check-metadata: $issues_file is not valid JSON"
fi

# ── the type axis: a container's child carries a type, and a client that cannot answer is named ─────────────
#
# The tracker groups a container's sub-issues by type, so a child carrying none does not appear under its
# container at all: nine children of a finished epic read as an empty epic although every link was correct
# (#911). Both fields come from the document the pass already reads, so this half costs no call.
container_type=$(jq -r '.roles.containerType // empty' "$profile")
# A document that carries no `issueType` key at all is a client that cannot answer, not a tracker where every
# item happens to be untyped: reading it as consistency is what let the nine children stay invisible.
read_state=$(printf '%s' "$issues_json" | jq -r '
  if length == 0 then "empty"
  elif ([.[] | has("issueType")] | any) then "readable"
  else "unreadable" end')
if [ "$read_state" = "unreadable" ]; then
  violate "document" "type-axis-unreadable" "the type axis could not be read: the document carries no issueType field"
fi
# The census over the same read: every open item carrying no issue type. It is a report, so nothing here touches
# the exit status (D1) — 60 legacy items must not turn a run red — and `--json` carries the same set under one
# field, so the acceptance number is read with `jq` and not by eye. Closed items are out of the set because the
# axis is a statement about the open backlog, and `--live` reads `--state all`.
if [ "$read_state" = "readable" ]; then
  untyped=$(printf '%s' "$issues_json" | jq -r '
    .[] | select((.state // "OPEN") != "CLOSED")
        | select((.issueType | if type == "object" then (.name // "") elif type == "string" then . else "" end) == "")
        | .number')
  untyped_count=$(printf '%s' "$untyped" | grep -c '[0-9]' || true)
fi
type_axis=$(printf '%s' "$issues_json" | jq -r '
  .[] | [ (.number | tostring),
          (.issueType | if type == "object" then (.name // "") elif type == "string" then . else "" end),
          (.parent | if type == "object" then ((.number // "") | tostring) else ((. // "") | tostring) end),
          (.state // "OPEN") ]
  | @tsv')
# Every parent another issue names, in any state: a container's children are counted from the same document the
# type axis reads, so an empty container costs no second call and a finished epic with closed children is not
# called empty.
parents_named=$(printf '%s\n' "$type_axis" | awk -F'\t' '$3 != "" { print $3 }' | sort -u)

issue_numbers=$(printf '%s' "$issues_json" | jq -r '.[].number')
# An item's settled state is stated twice: by the label the pre-screen reads as settled, and by the record a
# tombstone keeps in its own body. Both roles come from the profile, so a project with no tombstones declares an
# empty marker and checks nothing (#683).
status_prefix=$(issues_status_prefix) || issues_die "check-metadata: the status namespace cannot be resolved"
settled_record=$(jq -r '.roles.settledRecordMarker // empty' "$profile")
settled_statuses=$(jq -r '.roles.settledStatuses // [] | .[]' "$profile")
for number in $issue_numbers; do
  checked=$((checked + 1))
  labels=$(printf '%s' "$issues_json" | jq -r --argjson n "$number" \
    '[.[] | select(.number == $n) | .labels[]? | if type == "string" then . else .name end] | .[]')
  body=$(printf '%s' "$issues_json" | jq -r --argjson n "$number" '[.[] | select(.number == $n) | .body // ""] | .[0]')

  # Which type a child carries is the filer's judgement; that it carries one is the tracker's rule. A parent that
  # is not a container leaves the child out of scope, and so does a parent this window did not carry — the check
  # reads the parent's type from the same document rather than spending a call on it.
  child_fields=$(printf '%s\n' "$type_axis" | awk -F'\t' -v n="$number" '$1 == n { print $2 "\t" $3 "\t" $4; exit }')
  item_type=${child_fields%%$'\t'*}
  rest=${child_fields#*$'\t'}
  parent_number=${rest%%$'\t'*}
  item_state=${rest#*$'\t'}
  parent_type=""
  if [ -n "$parent_number" ]; then
    parent_type=$(printf '%s\n' "$type_axis" | awk -F'\t' -v n="$parent_number" '$1 == n { print $2; exit }')
  fi
  if [ -n "$container_type" ] && [ "$parent_type" = "$container_type" ] && [ -z "$item_type" ]; then
    violate "$number" "untyped-child" "container #$parent_number ($container_type), child type absent"
  fi
  # A container no issue names as parent is an empty container: a reshape that filed its children without
  # linking them leaves the parent looking empty, and the loop refuses it as work without ever saying so.
  if [ -n "$container_type" ] && [ "$item_type" = "$container_type" ] && [ "${item_state:-OPEN}" != "CLOSED" ]; then
    if ! printf '%s\n' "$parents_named" | grep -qxF "$number"; then
      violate "$number" "container-no-children" "container type $container_type, no issue names it as parent"
    fi
  fi

  bands_found=0
  band_label=""
  while IFS= read -r label; do
    [ -n "$label" ] || continue
    case "$label" in
      "$namespace${separator}"*)
        value="${label#"$namespace"$separator}"
        bands_found=$((bands_found + 1))
        band_label="$value"
        if ! printf '%s\n' "$band_ids" | grep -qxF "$value"; then
          violate "$number" "band-out-of-vocabulary" "$label"
        fi
        ;;
    esac
  done <<< "$labels"
  if [ "$bands_found" -gt 1 ]; then
    violate "$number" "multiple-bands" "$bands_found priority labels"
  fi

  marker=$(issues_prio_marker "$body")
  if [ -n "$marker" ]; then
    missing=""
    for field in $ISSUES_PRIO_FIELDS; do
      [ -n "$(issues_prio_field "$marker" "$field")" ] || missing="$missing $field"
    done
    [ -z "$missing" ] || violate "$number" "marker-incomplete" "missing:$missing"

    marker_band=$(issues_prio_field "$marker" band)
    marker_score=$(issues_prio_field "$marker" score)
    if [ -z "$band_label" ]; then
      violate "$number" "marker-without-label" "$marker_band"
    elif [ "$marker_band" != "$band_label" ]; then
      violate "$number" "band-mismatch" "marker=$marker_band label=$namespace$separator$band_label"
    fi
    case "$marker_score" in
      ''|*[!0-9]*) violate "$number" "score-not-a-number" "$marker_score" ;;
      *) if [ "$marker_score" -lt "$range_min" ] || [ "$marker_score" -gt "$range_max" ]; then
           violate "$number" "score-out-of-range" "$marker_score not in $range_min..$range_max"
         fi ;;
    esac
  elif [ -n "$band_label" ]; then
    violate "$number" "label-without-marker" "$namespace$separator$band_label"
  fi

  # A body that keeps a settled state of its own must carry a label the pre-screen reads as settled; a park once
  # wrote the hold state over that label while the record stayed, and the item read as work from then on (issue
  # #683, measured on #146 and, still today, on #148). Which half is the wrong one is a judgement, so this
  # reports and repairs nothing.
  if issues_records_settled_state "$body" "$settled_record"; then
    settled=0
    states=""
    while IFS= read -r label; do
      [ -n "$label" ] || continue
      case "$label" in
        "$status_prefix"*)
          states="${states:+$states }$label"
          value="${label#"$status_prefix"}"
          printf '%s\n' "$settled_statuses" | grep -qxF -- "$value" && settled=1
          ;;
      esac
    done <<< "$labels"
    if [ "$settled" -eq 0 ]; then
      violate "$number" "settled-record-displaced" "${states:-no status label}"
    fi
  fi
done

report
