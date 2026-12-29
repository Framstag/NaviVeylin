#!/usr/bin/env bash
# purity probe — the normative backlog document holds no dated measurement.
#
#   purity#theBacklogDocumentHoldsNoMeasuredFigure   guidelines/Backlog.md carries no `(measured YYYY-…)`
#   purity#theRationaleCompanionCarriesTheMeasurement guidelines/Backlog.why.md carries both measurements under a
#                                                     `## §3` anchor
#   purity#theBacklogDocumentKeepsItsRules            guidelines/Backlog.md keeps its rule statements and refusal
#                                                     paths (the counter-case: it passes on HEAD too)
#
# Usage: bash evidence/red-probe.sh [<xml-out>]
#   stdout: the human log   <xml-out> (default /dev/stdout): JUnit XML under the testsuite root name `purity`
set -u

here="$(cd "$(dirname "$0")" && pwd)"
root="$(git -C "$here" rev-parse --show-toplevel)"
norm="$root/guidelines/Backlog.md"
why="$root/guidelines/Backlog.why.md"

measured=$(grep -cE '\(measured [0-9]{4}-[0-9]{2}-[0-9]{2}' "$norm" | tr -d '[:space:]')
why_dates=$(grep -cE 'measured 2026-11-12|measured 2026-11-14' "$why" | tr -d '[:space:]')
why_anchor=$(grep -cE '^## §3 ' "$why" | tr -d '[:space:]')
rules=$(grep -cE 'type-opaque|a container.s child carries a type of its own' "$norm" | tr -d '[:space:]')

xml="${1:-/dev/stdout}"
failures=0
names=()
details=()
record() { # <name> <detail-or-empty>
  names+=("$1")
  details+=("$2")
  [ -n "$2" ] && failures=$((failures + 1)) || true
}

if [ "$measured" -eq 0 ]; then
  record "theBacklogDocumentHoldsNoMeasuredFigure" ""
else
  record "theBacklogDocumentHoldsNoMeasuredFigure" \
    "Backlog.md carries $measured dated measurement(s); the normative layer holds none"
fi

if [ "$why_dates" -ge 2 ] && [ "$why_anchor" -ge 1 ]; then
  record "theRationaleCompanionCarriesTheMeasurement" ""
else
  record "theRationaleCompanionCarriesTheMeasurement" \
    "Backlog.why.md carries $why_dates measurement date(s) and $why_anchor §3 anchor(s); expected both dates under an anchor"
fi

if [ "$rules" -ge 2 ]; then
  record "theBacklogDocumentKeepsItsRules" ""
else
  record "theBacklogDocumentKeepsItsRules" \
    "Backlog.md keeps only $rules of the 2 rule statements/refusal paths; the move must not delete a rule"
fi

{
  printf '<?xml version="1.0" encoding="UTF-8"?>\n'
  printf '<testsuite name="purity" tests="%s" failures="%s">\n' "${#names[@]}" "$failures"
  i=0
  while [ "$i" -lt "${#names[@]}" ]; do
    if [ -n "${details[$i]}" ]; then
      printf '  <testcase classname="purity" name="%s"><failure message="%s"></failure></testcase>\n' \
        "${names[$i]}" "${details[$i]}"
    else
      printf '  <testcase classname="purity" name="%s"></testcase>\n' "${names[$i]}"
    fi
    i=$((i + 1))
  done
  printf '</testsuite>\n'
} > "$xml"

i=0
while [ "$i" -lt "${#names[@]}" ]; do
  if [ -n "${details[$i]}" ]; then
    printf 'FAIL %s — %s\n' "${names[$i]}" "${details[$i]}"
  else
    printf 'PASS %s\n' "${names[$i]}"
  fi
  i=$((i + 1))
done
[ "$failures" -eq 0 ]
