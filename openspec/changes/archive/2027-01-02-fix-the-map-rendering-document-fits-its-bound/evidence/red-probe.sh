#!/usr/bin/env bash
# docsize probe — three cases over guidelines/MapRendering.md's byte count and the carrier of §4's dated
# follow-refresh measurement.
#
#   docsize#theMapRenderingDocumentFitsItsBound   guidelines/MapRendering.md costs <= 32000 bytes
#   docsize#theMeasurementMovedToTheRationale      the §4 measurement bullet is in MapRendering.why.md and
#                                                  no longer in MapRendering.md
#   docsize#theRuleStillStatesThePolicy            MapRendering.md §4 still states the rule (the counter-case:
#                                                  it passes on HEAD too, proving the ruler reads)
#
# Usage: bash evidence/red-probe.sh [<xml-out>]
#   stdout: the human log   <xml-out> (default /dev/stdout): JUnit XML under the testsuite root name `docsize`
set -u

here="$(cd "$(dirname "$0")" && pwd)"
root="$(git -C "$here" rev-parse --show-toplevel)"
bound=32000
doc="$root/guidelines/MapRendering.md"
why="$root/guidelines/MapRendering.why.md"
marker='Measured on a physical phone 2026-12-26'
rule='The follow frame is requested BEFORE the overrun margin is exhausted'

doc_bytes=$(wc -c < "$doc" | tr -d '[:space:]')
in_doc=$(grep -c "$marker" "$doc" || true)
in_why=$(grep -c "$marker" "$why" || true)
rule_doc=$(grep -c "$rule" "$doc" || true)

xml="${1:-/dev/stdout}"
failures=0
names=()
details=()
record() { # <name> <detail-or-empty>
  names+=("$1")
  details+=("$2")
  [ -n "$2" ] && failures=$((failures + 1)) || true
}

if [ "$doc_bytes" -le "$bound" ]; then
  record "theMapRenderingDocumentFitsItsBound" ""
else
  record "theMapRenderingDocumentFitsItsBound" "MapRendering.md is $doc_bytes bytes, past the bound $bound"
fi

if [ "$in_why" -ge 1 ] && [ "$in_doc" -eq 0 ]; then
  record "theMeasurementMovedToTheRationale" ""
else
  record "theMeasurementMovedToTheRationale" "MapRendering.why.md carries the §4 measurement: $in_why; MapRendering.md still carries it: $in_doc"
fi

if [ "$rule_doc" -ge 1 ]; then
  record "theRuleStillStatesThePolicy" ""
else
  record "theRuleStillStatesThePolicy" "MapRendering.md §4 no longer states the follow-refresh rule"
fi

# human log on stdout
echo "docsize probe over $root"
echo "  MapRendering.md bytes=$doc_bytes measurement-in-doc=$in_doc rule-in-doc=$rule_doc"
echo "  MapRendering.why.md measurement=$in_why"
for i in "${!names[@]}"; do
  if [ -n "${details[$i]}" ]; then
    echo "  FAIL ${names[$i]} — ${details[$i]}"
  else
    echo "  PASS ${names[$i]}"
  fi
done
echo "tests=3 failures=$failures"

# JUnit XML for the evidence pointer
{
  echo '<?xml version="1.0" encoding="UTF-8"?>'
  printf '<testsuite name="docsize" tests="3" failures="%s">\n' "$failures"
  for i in "${!names[@]}"; do
    printf '  <testcase classname="docsize" name="%s">' "${names[$i]}"
    if [ -n "${details[$i]}" ]; then
      printf '<failure message="%s"></failure>' "${details[$i]}"
    fi
    printf '</testcase>\n'
  done
  echo '</testsuite>'
} > "$xml"
