#!/usr/bin/env bash
# stale-branch.sh — the condition "a branch the run keeps has been kept past its bound".
#
# The run keeps every branch whose patch the base does not carry (`loop_unlanded_commits`, the reading
# `worktree.sh prune-landed` makes), and until this row existed nothing measured that population: not its
# size, not its age, not the item a branch names, not whether that item is still open (issue #1429).
#
# One row per branch, because the act is per branch — land it or delete it — and the identity is the branch
# itself (design D1). A row closes without a person when the branch is gone or its patch has landed (D3); a
# branch whose name carries no item number is still filed, naming that fact (D4). The sensor never deletes
# or rewrites a ref: that writer is `worktree.sh prune-landed` (D2).
#
# Inputs (set by `run.sh`): SENSORS_ROOT, SENSORS_THRESHOLD, SENSORS_NOW, SENSORS_CONDITIONS.
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/sensors/lib.sh
source "$here/../lib.sh"
# What a branch carries is one reading and it is the loop's own: the function `prune-landed` decides with.
# A reader that re-derived it would be a second answer to "has this landed", and the two would disagree the
# day one of them changed (design D3). It is read from this tooling's own copy, beside the sensor, so the
# repository under SENSORS_ROOT is data and never has to carry the reader.
# shellcheck source=tools/loop/lib.sh
if [ -r "$here/../../loop/lib.sh" ]; then source "$here/../../loop/lib.sh"; fi
if ! declare -f loop_unlanded_commits >/dev/null 2>&1; then
  sensors_emit_error '{"branch":"unknown"}' "no-branch-reading"
  exit 0
fi

root="${SENSORS_ROOT:-.}"
bound="${SENSORS_THRESHOLD:-}"
now="${SENSORS_NOW:-$(date +%s)}"

# The bound is the row's, never this script's: a condition that held its own figure would fire on a
# threshold nobody declared (design D5, D9).
case "$bound" in
  ''|*[!0-9]*) sensors_emit_error '{"branch":"unknown"}' "no-age-bound"; exit 0 ;;
esac

base=""
for candidate in origin/HEAD origin/main main; do
  if git -C "$root" rev-parse --verify --quiet "$candidate" >/dev/null 2>&1; then base="$candidate"; break; fi
done
if [ -z "$base" ]; then
  sensors_emit_error '{"branch":"unknown"}' "no-base-to-compare"
  exit 0
fi

if ! branches=$(git -C "$root" for-each-ref --format='%(refname) %(committerdate:unix)' refs/heads refs/remotes 2>/dev/null); then
  sensors_emit_error '{"branch":"unknown"}' "unreadable-branch-list"
  exit 0
fi

present=""
landed=""
findings=0
while IFS=' ' read -r ref stamp; do
  [ -n "${ref:-}" ] || continue
  case "$ref" in
    refs/remotes/*/HEAD) continue ;;
  esac
  name=${ref#refs/heads/}
  name=${name#refs/remotes/}
  [ -n "$name" ] || continue
  case "$name" in
    main|origin/main|HEAD) continue ;;
  esac
  present="$present$name"$'\n'

  if ! unlanded=$(loop_unlanded_commits "$root" "$base" "$ref" 2>/dev/null); then
    sensors_emit_error "$(jq -nc --arg b "$name" '{branch: $b}')" "unreadable-branch"
    continue
  fi
  # The base carries the branch's patch: nothing is kept here, and the row it filed — if any — closes.
  if [ -z "$unlanded" ]; then
    landed="$landed$name"$'\n'
    continue
  fi

  age=$(( (now - ${stamp:-$now}) / 86400 ))
  [ "$age" -ge 0 ] || age=0
  sensors_compare "$age" "$bound" greater-than || continue

  # The item the name carries, and whether the tracker still holds it: an unread tracker is said to be
  # unread rather than guessed (D5, `pr-conflicts`).
  item=$(printf '%s' "$name" | grep -oE 'issue-[0-9]+' | head -1 | tr -dc '0-9' || true)
  fields=$(jq -nc --arg branch "$name" '{branch: $branch}')
  fingerprint=$(sensors_fingerprint "$fields" "branch")
  if [ -z "$item" ]; then
    sensors_emit "$fingerprint" "$age" violation "$fields" "" \
      "a kept branch names no item" \
      "branch ${name} has been kept ${age} days (bound ${bound}) and its name carries no item number; its patch is not in ${base}"
  else
    state=unread
    if answer=$(gh issue view "$item" --json state --jq '.state' 2>/dev/null) && [ -n "$answer" ]; then
      state=$(printf '%s' "$answer" | tr '[:upper:]' '[:lower:]')
    fi
    sensors_emit "$fingerprint" "$age" violation "$fields" "" \
      "a kept branch is past its age bound" \
      "branch ${name} has been kept ${age} days (bound ${bound}), names item #${item} (tracker ${state}), and its patch is not in ${base}"
  fi
  findings=$((findings + 1))
done <<< "$branches"

# A row whose branch is gone, or whose patch the base now carries, closes here — the closure names the
# reading that closed it, and no person is asked to remember a branch that no longer needs them (D3).
while IFS= read -r fields; do
  [ -n "$fields" ] || continue
  branch=$(jq -r '.branch // empty' <<< "$fields")
  [ -n "$branch" ] || continue
  case "$branch" in none|unknown) continue ;; esac
  if printf '%s' "$landed" | grep -qxF -- "$branch"; then
    measurement=landed
    claim="branch ${branch} carries nothing ${base} does not have"
  elif printf '%s' "$present" | grep -qxF -- "$branch"; then
    continue
  else
    measurement=gone
    claim="branch ${branch} is no longer in this repository"
  fi
  fingerprint=$(sensors_fingerprint "$fields" "branch")
  sensors_emit "$fingerprint" "$measurement" clear "$fields" "" \
    "the kept branch needs nobody any more" "$claim"
  findings=$((findings + 1))
done < <(jq -c '.[]? | select(.state == "OPEN") | (.condition // {}) | select(length > 0)' <<< "${SENSORS_CONDITIONS:-[]}")

# A row that found nothing must say so: the runner reads a row that printed nothing as a failed check, and
# "no branch is past its bound" is a verdict, not silence (`backlog-sensors`, three outcomes). The identity
# is the row's own, so the finding lands on no issue and closes nothing.
if [ "$findings" -eq 0 ]; then
  fields='{"branch":"none"}'
  fingerprint=$(sensors_fingerprint "$fields" "branch")
  sensors_emit "$fingerprint" "0" clear "$fields" "" \
    "no kept branch is past its age bound" \
    "every branch the run keeps is younger than ${bound} days, and no kept branch has lost its item"
fi
