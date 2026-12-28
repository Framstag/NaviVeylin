#!/usr/bin/env bash
# docpurity probe — the normative Build document holds no issue-number provenance.
#
#   docpurity#theBuildDocumentCarriesNoIssueReference    guidelines/Build.md names no `issue #N`
#   docpurity#theComparisonRuleSurvivesInTheBuildDocument the rule text the citation sat beside survives
#                                                         (the counter-case: it passes on HEAD too, so the fix
#                                                         cannot pass by deleting the rule)
#   docpurity#theRationaleCompanionCarriesTheProvenance   guidelines/Build.why.md carries the issue numbers
#
# Usage: bash evidence/red-probe.sh [<xml-out>]
#   stdout: the human log   <xml-out> (default /dev/stdout): JUnit XML under the testsuite root name `docpurity`
set -u

here="$(cd "$(dirname "$0")" && pwd)"
root="$(git -C "$here" rev-parse --show-toplevel)"
base="$root/guidelines/Build.md"
why="$root/guidelines/Build.why.md"

# Join lines so a citation a writer split across two lines is still counted.
joined="$(tr '\n' ' ' < "$base")"
citations=$(printf '%s' "$joined" | grep -oE 'issue[s]?[[:space:]]+#[0-9]+' | wc -l | tr -d '[:space:]')
rule_kept=0
printf '%s' "$joined" | grep -q 'stripped from both before the comparison' && rule_kept=1
missing=""
if [ -f "$why" ]; then
  for n in 781 779 1181; do
    grep -q "issue #$n" "$why" || missing="${missing}${missing:+, }#$n"
  done
else
  missing="#781, #779, #1181 (no Build.why.md)"
fi

xml="${1:-/dev/stdout}"
failures=0
names=()
details=()
record() { # <name> <detail-or-empty>
  names+=("$1")
  details+=("$2")
  [ -n "$2" ] && failures=$((failures + 1)) || true
}

if [ "$citations" -eq 0 ]; then
  record "theBuildDocumentCarriesNoIssueReference" ""
else
  record "theBuildDocumentCarriesNoIssueReference" \
    "Build.md names $citations issue citation(s); the normative layer holds none"
fi

if [ "$rule_kept" -eq 1 ]; then
  record "theComparisonRuleSurvivesInTheBuildDocument" ""
else
  record "theComparisonRuleSurvivesInTheBuildDocument" \
    "Build.md no longer states the comparison rule the citations sat beside"
fi

if [ -z "$missing" ]; then
  record "theRationaleCompanionCarriesTheProvenance" ""
else
  record "theRationaleCompanionCarriesTheProvenance" \
    "Build.why.md lacks $missing"
fi

{
  printf '<?xml version="1.0" encoding="UTF-8"?>\n'
  printf '<testsuite name="docpurity" tests="%s" failures="%s">\n' "${#names[@]}" "$failures"
  i=0
  while [ "$i" -lt "${#names[@]}" ]; do
    if [ -n "${details[$i]}" ]; then
      printf '  <testcase classname="docpurity" name="%s"><failure message="%s"></failure></testcase>\n' \
        "${names[$i]}" "${details[$i]}"
    else
      printf '  <testcase classname="docpurity" name="%s"></testcase>\n' "${names[$i]}"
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
