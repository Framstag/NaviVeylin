#!/usr/bin/env bash
# docpurity probe — three cases over the tracker provenance the normative evidence document carries.
#
#   docpurity#theEvidenceDocumentCarriesNoIssueReference  guidelines/BuildEvidence.md carries no `issue #N`
#   docpurity#theMovedProvenanceIsInTheWhyCompanion       the six moved issue numbers are in BuildEvidence.why.md
#   docpurity#theWhyCompanionMayCarryProvenance           the companion carries `issue #N` (the counter-case: it
#                                                         passes on HEAD too, so it proves the ruler reads both
#                                                         files and that only the normative layer is refused)
#
# Usage: bash evidence/red-probe.sh [<xml-out>]
#   stdout: the human log   <xml-out> (default /dev/stdout): JUnit XML under the testsuite root name `docpurity`
set -u

here="$(cd "$(dirname "$0")" && pwd)"
root="$(git -C "$here" rev-parse --show-toplevel)"
base="$root/guidelines/BuildEvidence.md"
why="$root/guidelines/BuildEvidence.why.md"
moved=(1279 861 921 944 1391 907)

base_hits=$(grep -c 'issue #[0-9]' "$base" || true)
why_hits=$(grep -c 'issue #[0-9]' "$why" || true)
missing=""
for n in "${moved[@]}"; do
  grep -q "issue #$n" "$why" || missing="${missing}${missing:+, }#$n"
done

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
  record "theEvidenceDocumentCarriesNoIssueReference" ""
else
  record "theEvidenceDocumentCarriesNoIssueReference" "BuildEvidence.md carries $base_hits issue reference(s)"
fi

if [ -z "$missing" ]; then
  record "theMovedProvenanceIsInTheWhyCompanion" ""
else
  record "theMovedProvenanceIsInTheWhyCompanion" "BuildEvidence.why.md lacks $missing"
fi

if [ "$why_hits" -ge 1 ]; then
  record "theWhyCompanionMayCarryProvenance" ""
else
  record "theWhyCompanionMayCarryProvenance" "BuildEvidence.why.md carries no issue reference"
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
