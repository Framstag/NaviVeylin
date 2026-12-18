#!/usr/bin/env bash
# question-shape-probe.sh — the red/after probe for issue #1427.
#
# The issue tooling's self-test derives the tree it drives from its own path, so the red half cannot point the engine
# elsewhere by an environment variable. This probe copies `tools/issues` out of the root into a scratch tree and, with
# `--engine base`, restores `create.sh` from the base commit there — the engine as HEAD has it, the case list as the
# change adds it. One case runs, and the tally is printed and, with `--out`, written as JUnit XML.
#
# Usage: bash evidence/question-shape-probe.sh [--root <dir>] [--engine base|tree] [--out <xml>]
# Exit:  0 the case passed, 1 it failed, 2 the probe could not run.
set -uo pipefail
case_name='create#aTierBWithStringQuestionsIsRefused'
base=79efe07befab6c263530788d8c5c5c748fdef86f
root="."
engine="tree"
out=""
while [ $# -gt 0 ]; do
  case "$1" in
    --root) root="${2:?--root needs a value}"; shift 2 ;;
    --engine) engine="${2:?--engine needs a value}"; shift 2 ;;
    --out) out="${2:?--out needs a value}"; shift 2 ;;
    *) printf '%s: unknown argument %s\n' "$(basename -- "$0")" "$1" >&2; exit 2 ;;
  esac
done
case "$engine" in
  base|tree) ;;
  *) printf 'question-shape-probe: --engine is base or tree, not %s\n' "$engine" >&2; exit 2 ;;
esac
work=$(mktemp -d "${TMPDIR:-/tmp}/question-shape.XXXXXX") || exit 2
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/tools" || exit 2
cp -a "$root/tools/." "$work/tools/" || exit 2
if [ "$engine" = base ]; then
  git -C "$root" show "$base:tools/issues/create.sh" > "$work/tools/issues/create.sh" || exit 2
fi
log=$(bash "$work/tools/issues/tests/issue-tooling-selftest.sh" --case "$case_name" 2>&1)
status=$?
printf '%s\n' "$log"
failures=0
[ "$status" -eq 0 ] || failures=1
stamp=$(date -u +%Y-%m-%dT%H:%M:%SZ)
if [ -n "$out" ]; then
  {
    printf '<testsuite name="question-shape" tests="1" failures="%s" errors="0" timestamp="%s">\n' "$failures" "$stamp"
    if [ "$failures" -eq 0 ]; then
      printf '  <testcase classname="create" name="aTierBWithStringQuestionsIsRefused"/>\n'
    else
      printf '  <testcase classname="create" name="aTierBWithStringQuestionsIsRefused"><failure message="plain-string questions were filed instead of refused"/></testcase>\n'
    fi
    printf '</testsuite>\n'
  } > "$out"
fi
printf 'PROBE engine=%s case=%s tests=1 failures=%s timestamp=%s\n' "$engine" "$case_name" "$failures" "$stamp"
exit "$status"
