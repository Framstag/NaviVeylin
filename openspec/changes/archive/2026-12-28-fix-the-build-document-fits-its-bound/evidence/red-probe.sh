#!/usr/bin/env bash
# docsize probe — three cases over the guideline documents' byte counts and the carrier of sections 5, 8 and 9.
#
#   docsize#theBuildDocumentFitsItsBound            guidelines/Build.md costs <= 32000 bytes
#   docsize#theReleaseSectionsMovedToTheirDocument  sections 5, 8 and 9's headings are in BuildRelease.md, and
#                                                    Build.md carries the stubs that point there
#   docsize#theTestDocumentFitsItsBound             guidelines/BuildTests.md costs <= 32000 bytes (the
#                                                    counter-case: it passes on HEAD too, proving the ruler reads)
#
# Usage: bash evidence/red-probe.sh [<xml-out>]
#   stdout: the human log   <xml-out> (default /dev/stdout): JUnit XML under the testsuite root name `docsize`
set -u

here="$(cd "$(dirname "$0")" && pwd)"
root="$(git -C "$here" rev-parse --show-toplevel)"
bound=32000
build="$root/guidelines/Build.md"
rel="$root/guidelines/BuildRelease.md"
tests="$root/guidelines/BuildTests.md"

build_bytes=$(wc -c < "$build" | tr -d '[:space:]')
tests_bytes=$(wc -c < "$tests" | tr -d '[:space:]')
build_sec=$(grep -c '^## [589]\.' "$build" || true)
if [ -f "$rel" ]; then
  rel_bytes=$(wc -c < "$rel" | tr -d '[:space:]')
  rel_sec=$(grep -c '^## [589]\.' "$rel" || true)
  stub5=$(grep -c 'Moved to `BuildRelease.md` §5' "$build" || true)
  stub8=$(grep -c 'Moved to `BuildRelease.md` §8' "$build" || true)
  stub9=$(grep -c 'Moved to `BuildRelease.md` §9' "$build" || true)
else
  rel_bytes=absent
  rel_sec=0
  stub5=0
  stub8=0
  stub9=0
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

if [ "$build_bytes" -le "$bound" ]; then
  record "theBuildDocumentFitsItsBound" ""
else
  record "theBuildDocumentFitsItsBound" "Build.md is $build_bytes bytes, past the bound $bound"
fi

if [ "$rel_sec" -eq 3 ] && [ "$stub5" -ge 1 ] && [ "$stub8" -ge 1 ] && [ "$stub9" -ge 1 ]; then
  record "theReleaseSectionsMovedToTheirDocument" ""
elif [ ! -f "$rel" ]; then
  record "theReleaseSectionsMovedToTheirDocument" "BuildRelease.md does not exist"
else
  record "theReleaseSectionsMovedToTheirDocument" "BuildRelease.md carries $rel_sec of 3 headings; Build.md stubs point at it: §5=$stub5 §8=$stub8 §9=$stub9"
fi

if [ "$tests_bytes" -le "$bound" ]; then
  record "theTestDocumentFitsItsBound" ""
else
  record "theTestDocumentFitsItsBound" "BuildTests.md is $tests_bytes bytes, past the bound $bound"
fi

# human log on stdout
echo "docsize probe over $root"
echo "  Build.md bytes=$build_bytes headings5-9=$build_sec"
echo "  BuildRelease.md bytes=$rel_bytes headings5-9=$rel_sec"
echo "  BuildTests.md bytes=$tests_bytes"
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
