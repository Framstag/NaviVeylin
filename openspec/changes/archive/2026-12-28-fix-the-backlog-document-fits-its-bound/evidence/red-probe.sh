#!/usr/bin/env bash
# docsize probe — three cases over the guideline documents' byte counts and the carrier of sections 5, 5a–5d and 6.
#
#   docsize#theBacklogDocumentFitsItsBound             guidelines/Backlog.md costs <= 32000 bytes
#   docsize#theWritingAndWorkSectionsMovedToTheirDocument
#                                                      sections 5, 5a, 5b, 5c, 5d and 6's headings are in
#                                                      BacklogWorkflow.md, and Backlog.md carries the stubs that
#                                                      point there
#   docsize#theToolingDocumentFitsItsBound             guidelines/BacklogTooling.md costs <= 32000 bytes (the
#                                                      counter-case: it passes on HEAD too, proving the ruler reads)
#
# Usage: bash evidence/red-probe.sh [<xml-out>]
#   stdout: the human log   <xml-out> (default /dev/stdout): JUnit XML under the testsuite root name `docsize`
set -u

here="$(cd "$(dirname "$0")" && pwd)"
root="$(git -C "$here" rev-parse --show-toplevel)"
bound=32000
backlog="$root/guidelines/Backlog.md"
workflow="$root/guidelines/BacklogWorkflow.md"
tooling="$root/guidelines/BacklogTooling.md"

backlog_bytes=$(wc -c < "$backlog" | tr -d '[:space:]')
tooling_bytes=$(wc -c < "$tooling" | tr -d '[:space:]')
if [ -f "$workflow" ]; then
  workflow_bytes=$(wc -c < "$workflow" | tr -d '[:space:]')
  workflow_sec=$(grep -cE '^## (5|5a|5b|5c|5d|6)\.' "$workflow" || true)
  stub=$(grep -c 'Moved to `BacklogWorkflow.md` §' "$backlog" || true)
else
  workflow_bytes=absent
  workflow_sec=0
  stub=0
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

if [ "$backlog_bytes" -le "$bound" ]; then
  record "theBacklogDocumentFitsItsBound" ""
else
  record "theBacklogDocumentFitsItsBound" "Backlog.md is $backlog_bytes bytes, past the bound $bound"
fi

if [ -f "$workflow" ] && [ "$workflow_sec" -eq 6 ] && [ "$stub" -eq 6 ] && [ "$workflow_bytes" -le "$bound" ]; then
  record "theWritingAndWorkSectionsMovedToTheirDocument" ""
elif [ ! -f "$workflow" ]; then
  record "theWritingAndWorkSectionsMovedToTheirDocument" "BacklogWorkflow.md does not exist"
else
  record "theWritingAndWorkSectionsMovedToTheirDocument" "BacklogWorkflow.md carries $workflow_sec of 6 headings ($workflow_bytes bytes); Backlog.md stubs point at it: $stub of 6"
fi

if [ "$tooling_bytes" -le "$bound" ]; then
  record "theToolingDocumentFitsItsBound" ""
else
  record "theToolingDocumentFitsItsBound" "BacklogTooling.md is $tooling_bytes bytes, past the bound $bound"
fi

# human log on stdout
echo "docsize probe over $root"
echo "  Backlog.md bytes=$backlog_bytes stubs=$stub"
echo "  BacklogWorkflow.md bytes=$workflow_bytes headings=$workflow_sec"
echo "  BacklogTooling.md bytes=$tooling_bytes"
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
