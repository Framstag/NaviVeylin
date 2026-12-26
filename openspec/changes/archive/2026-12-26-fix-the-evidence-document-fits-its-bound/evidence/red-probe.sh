#!/usr/bin/env bash
# docsize probe — three cases over the two guideline documents' byte counts and the carrier of section 11.
#
#   docsize#theEvidenceDocumentFitsItsBound    guidelines/BuildEvidence.md costs <= 32000 bytes
#   docsize#theSectionMovedToTheNativeDocument section 11's heading is in BuildNative.md, not BuildEvidence.md
#   docsize#theNativeDocumentFitsItsBound      guidelines/BuildNative.md costs <= 32000 bytes (the counter-case:
#                                              it passes on HEAD too, so it proves the ruler reads both counts)
#
# Usage: bash evidence/red-probe.sh [<xml-out>]
#   stdout: the human log   <xml-out> (default /dev/stdout): JUnit XML under the testsuite root name `docsize`
set -u

here="$(cd "$(dirname "$0")" && pwd)"
root="$(git -C "$here" rev-parse --show-toplevel)"
bound=32000
ev="$root/guidelines/BuildEvidence.md"
nat="$root/guidelines/BuildNative.md"

ev_bytes=$(wc -c < "$ev" | tr -d '[:space:]')
nat_bytes=$(wc -c < "$nat" | tr -d '[:space:]')
ev_sec=$(grep -c '^## 11\.' "$ev" || true)
nat_sec=$(grep -c '^## 11\.' "$nat" || true)

xml="${1:-/dev/stdout}"
failures=0
names=()
details=()
record() { # <name> <detail-or-empty>
  names+=("$1")
  details+=("$2")
  [ -n "$2" ] && failures=$((failures + 1)) || true
}

if [ "$ev_bytes" -le "$bound" ]; then
  record "theEvidenceDocumentFitsItsBound" ""
else
  record "theEvidenceDocumentFitsItsBound" "BuildEvidence.md is $ev_bytes bytes, past the bound $bound"
fi

if [ "$nat_sec" -ge 1 ] && [ "$ev_sec" -eq 0 ]; then
  record "theSectionMovedToTheNativeDocument" ""
elif [ "$ev_sec" -ge 1 ]; then
  record "theSectionMovedToTheNativeDocument" "section 11 is still carried by BuildEvidence.md"
else
  record "theSectionMovedToTheNativeDocument" "section 11 is not carried by BuildNative.md"
fi

if [ "$nat_bytes" -le "$bound" ]; then
  record "theNativeDocumentFitsItsBound" ""
else
  record "theNativeDocumentFitsItsBound" "BuildNative.md is $nat_bytes bytes, past the bound $bound"
fi

# human log on stdout
echo "docsize probe over $root"
echo "  BuildEvidence.md bytes=$ev_bytes section11=$ev_sec"
echo "  BuildNative.md bytes=$nat_bytes section11=$nat_sec"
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
