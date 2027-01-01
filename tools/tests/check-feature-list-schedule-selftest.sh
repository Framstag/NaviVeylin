#!/usr/bin/env bash
# Self-test for check-feature-list-schedule.sh: one case per assertion of the check, each planting a broken
# workflow, a broken wrapper or a build file that calls the tool in a throwaway tree and requiring the checker
# to fail *naming file and line*. The cases are the ones
# `openspec/specs/feature-list-generation/spec.md` names:
#
#   feature-list-schedule#theScheduledRunCarriesTheVersion   the landed files pass as they stand
#   feature-list-schedule#aMissingScheduleIsReported         a workflow without a cron reddens the check
#   feature-list-schedule#aMissingVersionInputIsReported     a dispatch without a version input reddens the check
#   feature-list-schedule#aMissingVersionArgumentIsReported  a run that passes no --release reddens the check
#   feature-list-schedule#aMissingPhraseSeamIsReported       a run that fills no seam reddens the check
#   feature-list-schedule#aMissingPublishStepIsReported      a run that commits nothing reddens the check
#   feature-list-schedule#aSwallowedFailureIsReported        a swallowed failure reddens the check
#   feature-list-schedule#aLocalVersionFileIsReported        a run that reads the machine-local version file
#                                                            reddens the check
#   feature-list-schedule#aModelInTheReleaseBuildIsReported  a Gradle file that calls the tool reddens the check
#
# The fixtures are the repository's own files (the workflow, the phrasing wrapper and the app's build file),
# copied into a temporary tree per case — no build, no device, no network and no model.
#
# Usage: check-feature-list-schedule-selftest.sh [--root <dir>] [--case <name>] [--list]
# Exit 0 when every case passes, 1 when one fails, 2 when --case names no case of this suite.
set -uo pipefail

repo=""
only=""
list=0
while [ $# -gt 0 ]; do
  case "$1" in
    --root) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { echo "check-feature-list-schedule-selftest: --root needs a value" >&2; exit 2; }; repo="${2:-}"; shift 2 ;;
    --case) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { echo "check-feature-list-schedule-selftest: --case needs a value" >&2; exit 2; }; only="${2:-}"; shift 2 ;;
    --list) list=1; shift ;;
    -h|--help) sed -n '2,24p' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) echo "check-feature-list-schedule-selftest: unknown argument '$1'" >&2; exit 2 ;;
  esac
done
[ -n "$repo" ] || repo=$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel 2>/dev/null) || repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
checker="$repo/tools/check-feature-list-schedule.sh"
[ -f "$checker" ] || { echo "check-feature-list-schedule-selftest: no $checker" >&2; exit 2; }

cases=(
  'feature-list-schedule#theScheduledRunCarriesTheVersion'
  'feature-list-schedule#aMissingScheduleIsReported'
  'feature-list-schedule#aMissingVersionInputIsReported'
  'feature-list-schedule#aMissingVersionArgumentIsReported'
  'feature-list-schedule#aMissingPhraseSeamIsReported'
  'feature-list-schedule#aMissingPublishStepIsReported'
  'feature-list-schedule#aSwallowedFailureIsReported'
  'feature-list-schedule#aLocalVersionFileIsReported'
  'feature-list-schedule#aModelInTheReleaseBuildIsReported'
)

if [ "$list" -eq 1 ]; then
  printf '%s\n' "${cases[@]}"
  exit 0
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

wf_rel=".github/workflows/feature-list.yml"
phrase_rel="tools/feature-list/phrase-pi.sh"
gradle_rel="app/build.gradle.kts"

total=0
failed=0
fail() { # fail <case> <why> <output>
  printf 'FAIL %s: %s\n%s\n' "$1" "$2" "$3"
  failed=$((failed + 1))
}

# fresh — the repository's own files, copied into the throwaway tree, so every case starts from what landed.
# A file the tree does not carry is copied as nothing: the case then fails on the checker's own report, which is
# what a case on a tree without the change must show.
fresh() {
  rm -rf "$tmp/.github" "$tmp/tools" "$tmp/app"
  mkdir -p "$tmp/.github/workflows" "$tmp/tools/feature-list" "$tmp/app"
  [ -f "$repo/$wf_rel" ] && cp "$repo/$wf_rel" "$tmp/$wf_rel"
  [ -f "$repo/$phrase_rel" ] && cp "$repo/$phrase_rel" "$tmp/$phrase_rel"
  [ -f "$repo/$gradle_rel" ] && cp "$repo/$gradle_rel" "$tmp/$gradle_rel"
  return 0
}

plant() { # plant <case> <relative path> <sed expression>
  if [ ! -f "$tmp/$2" ]; then
    fail "$1" "(the file $2 is not in the tree, so nothing could be planted)" ""
    return 1
  fi
  sed -i "$3" "$tmp/$2" || { fail "$1" "(planting $2 failed)" ""; return 1; }
  return 0
}

check_fails() { # check_fails <case> <file> <message>
  local out rc=0
  out=$(bash "$checker" --root "$tmp" 2>&1) || rc=$?
  if [ "$rc" -ne 1 ]; then
    fail "$1" "(expected exit 1, got $rc)" "$out"
    return 1
  fi
  case "$out" in
    *"file=$2,line="*) ;;
    *) fail "$1" "(the report does not name $2 and a line)" "$out"; return 1 ;;
  esac
  case "$out" in
    *"$3"*) ;;
    *) fail "$1" "(the report does not name '$3')" "$out"; return 1 ;;
  esac
  return 0
}

check_passes() { # check_passes <case>
  local out rc=0
  out=$(bash "$checker" --root "$tmp" 2>&1) || rc=$?
  if [ "$rc" -ne 0 ]; then
    fail "$1" "(expected exit 0, got $rc)" "$out"
    return 1
  fi
  case "$out" in
    *'feature list schedule:'*) ;;
    *) fail "$1" "(no summary line)" "$out"; return 1 ;;
  esac
  return 0
}

run_case() {
  total=$((total + 1))
  case "$1" in
    'feature-list-schedule#theScheduledRunCarriesTheVersion')
      # The landed workflow, the landed wrapper and the app's build file, as they stand.
      fresh
      check_passes "$1"
      ;;
    'feature-list-schedule#aMissingScheduleIsReported')
      # A workflow that lost its cron runs on nobody's clock.
      fresh
      plant "$1" "$wf_rel" 's|^[[:space:]]*-[[:space:]]*cron:.*$||' || return 1
      check_fails "$1" "$wf_rel" "the run carries no cron"
      ;;
    'feature-list-schedule#aMissingVersionInputIsReported')
      # A dispatch that asks for no version, and a schedule that cannot ask at all.
      fresh
      plant "$1" "$wf_rel" 's|^[[:space:]]*version:[[:space:]]*$|      release:|' || return 1
      check_fails "$1" "$wf_rel" "the dispatch carries no version input"
      ;;
    'feature-list-schedule#aMissingVersionArgumentIsReported')
      # A run that passes no --release writes no notes: the version is an input.
      fresh
      plant "$1" "$wf_rel" 's|--release|--version-of|' || return 1
      check_fails "$1" "$wf_rel" "the run passes no --release"
      ;;
    'feature-list-schedule#aMissingPhraseSeamIsReported')
      # A run that fills no seam writes a catalogue of capability names, not prose.
      fresh
      plant "$1" "$wf_rel" 's|--phrase-cmd|--phrasing-command|' || return 1
      check_fails "$1" "$wf_rel" "the run passes no --phrase-cmd"
      ;;
    'feature-list-schedule#aMissingPublishStepIsReported')
      # A run that regenerates and drops the result leaves the documents stale.
      fresh
      plant "$1" "$wf_rel" 's|git commit|git --no-commit|' || return 1
      check_fails "$1" "$wf_rel" "the run commits nothing"
      ;;
    'feature-list-schedule#aSwallowedFailureIsReported')
      # A step that swallows the failure publishes a half-written document and calls the run green.
      fresh
      plant "$1" "$wf_rel" 's|^\(      - name: Generate the documents\)$|\1\n        continue-on-error: true|' || return 1
      check_fails "$1" "$wf_rel" "a step swallows the failure"
      ;;
    'feature-list-schedule#aLocalVersionFileIsReported')
      # The version state file is gitignored and machine-local: a checkout and CI have none.
      fresh
      plant "$1" "$wf_rel" 's|^\(      - name: Resolve the version\)$|\1\n        run: cat app/release-version.properties|' || return 1
      check_fails "$1" "$wf_rel" "the run reads the version state file"
      ;;
    'feature-list-schedule#aModelInTheReleaseBuildIsReported')
      # A release that depends on a model is a release that can fail without one.
      fresh
      plant "$1" "$gradle_rel" '$a tasks.register("regenerateFeatureList") { exec { commandLine("bash", "tools/gen-feature-list.sh", "--release", "2026-01-01-1") } }' || return 1
      check_fails "$1" "$gradle_rel" "must not depend on a model"
      ;;
    *)
      printf 'FAIL %s: no such case\n' "$1" >&2
      failed=$((failed + 1))
      ;;
  esac
}

if [ -n "$only" ]; then
  matched=0
  for c in "${cases[@]}"; do
    [ "$c" = "$only" ] || continue
    matched=1
    run_case "$c"
  done
  if [ "$matched" -eq 0 ]; then
    printf 'check-feature-list-schedule-selftest: no case named %s\n' "$only" >&2
    exit 2
  fi
else
  for c in "${cases[@]}"; do
    run_case "$c"
  done
fi

printf '%d of %d cases passed\n' "$((total - failed))" "$total"
[ "$failed" -eq 0 ] || exit 1
exit 0
