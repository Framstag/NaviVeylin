#!/usr/bin/env bash
# docpurity probe — three cases over the dated measurement the normative feature-list document carries.
#
#   docpurity#theFeatureListDocumentCarriesNoMeasuredFigure  guidelines/FeatureList.md carries no `(measured YYYY-`
#   docpurity#theMovedMeasurementIsInTheWhyCompanion         the 2026-11-20 measurement is in FeatureList.why.md
#   docpurity#theRuleStatementStaysInTheBaseDocument         the section's rule bullet stays (the counter-case: it
#                                                            passes on HEAD too, so it proves the ruler reads both
#                                                            files and that only the normative layer is refused)
#
# Usage: bash evidence/red-probe.sh [--root <dir>] [<xml-out>]
#   --root <dir>  the tree to read (default: this checkout's toplevel). The red run points it at a checkout of
#                 the base content; the green run leaves it unset.
#   stdout: the human log   <xml-out> (default /dev/stdout): JUnit XML under the testsuite root name `docpurity`
set -u

here="$(cd "$(dirname "$0")" && pwd)"
root=""
xml="/dev/stdout"
while [ $# -gt 0 ]; do
  case "$1" in
    --root) root="${2:-}"; shift 2 ;;
    *) xml="$1"; shift ;;
  esac
done
[ -n "$root" ] || root="$(git -C "$here" rev-parse --show-toplevel)"
base="$root/guidelines/FeatureList.md"
why="$root/guidelines/FeatureList.why.md"

base_hits=$(grep -cE '\(measured [0-9]{4}-' "$base" || true)
why_hits=0
[ -f "$why" ] && why_hits=$(grep -cE '\(measured [0-9]{4}-' "$why" || true)

rule_ok=0
grep -q 'Rule: a capability is classified in the change that writes its delta' "$base" && rule_ok=1

failures=0
names=()
details=()
record() { # <name> <detail-or-empty>
  names+=("$1")
  details+=("$2")
  [ -n "$2" ] && failures=$((failures + 1)) || true
}

if [ "$base_hits" -eq 0 ]; then
  record "theFeatureListDocumentCarriesNoMeasuredFigure" ""
else
  record "theFeatureListDocumentCarriesNoMeasuredFigure" "FeatureList.md carries $base_hits measured figure(s)"
fi

if [ "$why_hits" -ge 1 ]; then
  record "theMovedMeasurementIsInTheWhyCompanion" ""
else
  record "theMovedMeasurementIsInTheWhyCompanion" "FeatureList.why.md carries no measured figure"
fi

if [ "$rule_ok" -eq 1 ]; then
  record "theRuleStatementStaysInTheBaseDocument" ""
else
  record "theRuleStatementStaysInTheBaseDocument" "FeatureList.md lost the section's rule statement"
fi

echo "tests=3 failures=$failures"
for i in "${!names[@]}"; do
  if [ -n "${details[$i]}" ]; then
    echo "  FAIL ${names[$i]} — ${details[$i]}"
  else
    echo "  PASS ${names[$i]}"
  fi
done

# JUnit XML for the evidence pointer
{
  echo '<?xml version="1.0" encoding="UTF-8"?>'
  printf '<testsuite name="docpurity" tests="3" failures="%s">\n' "$failures"
  for i in "${!names[@]}"; do
    printf '  <testcase classname="docpurity" name="%s">' "${names[$i]}"
    if [ -n "${details[$i]}" ]; then
      printf '<failure message="%s"></failure>' "${details[$i]}"
    fi
    printf '</testcase>\n'
  done
  echo '</testsuite>'
} > "$xml"
