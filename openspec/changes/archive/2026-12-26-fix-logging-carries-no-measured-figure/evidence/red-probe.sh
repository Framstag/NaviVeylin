#!/usr/bin/env bash
# docpurity probe — three cases over the measured figure the normative logging document carries.
#
#   docpurity#theLoggingDocumentCarriesNoMeasuredFigure  guidelines/Logging.md carries no `(measured YYYY-` figure
#   docpurity#theMovedFigureIsInTheCompanion             the moved figure is stated in guidelines/Logging.recipes.md
#   docpurity#theStylesheetRuleStays                     the stylesheet-count rule statement stays in
#                                                         Logging.md (the counter-case: it passes on HEAD too,
#                                                         so it proves the ruler reads both files and that only
#                                                         the measured figure is refused)
#
# Usage: bash evidence/red-probe.sh [<xml-out>]
#   stdout: the human log   <xml-out> (default /dev/stdout): JUnit XML under the testsuite root name `docpurity`
set -u

here="$(cd "$(dirname "$0")" && pwd)"
root="$(git -C "$here" rev-parse --show-toplevel)"
base="$root/guidelines/Logging.md"
companion="$root/guidelines/Logging.recipes.md"
moved=(196 "2026-11-13" "amenity.oss: 103")

base_hits=$(grep -Ec '\(measured [0-9]{4}-' "$base" || true)
missing=""
for t in "${moved[@]}"; do
  grep -qF "$t" "$companion" || missing="${missing}${missing:+, }$t"
done
rule=$(grep -c 'once per parsed style file' "$base" || true)

xml="${1:-/dev/stdout}"
failures=0
names=()
details=()
record() { # <name> <detail-or-empty>
  names+=("$1")
  details+=("$2")
  [ -n "$2" ] && failures=$((failures + 1)) || true
}

if [ "$base_hits" -eq 0 ]; then
  record "theLoggingDocumentCarriesNoMeasuredFigure" ""
else
  record "theLoggingDocumentCarriesNoMeasuredFigure" "Logging.md carries $base_hits measured figure(s)"
fi

if [ -z "$missing" ]; then
  record "theMovedFigureIsInTheCompanion" ""
else
  record "theMovedFigureIsInTheCompanion" "Logging.recipes.md lacks $missing"
fi

if [ "$rule" -ge 1 ]; then
  record "theStylesheetRuleStays" ""
else
  record "theStylesheetRuleStays" "Logging.md no longer states the stylesheet-count rule"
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
