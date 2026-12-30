#!/usr/bin/env bash
# purity probe — the normative backlog document holds no issue-number provenance or dated measurement.
#
#   purity#theBacklogDocumentHoldsNoIssueCitation     guidelines/Backlog.md names no `issue #N`
#   purity#theBacklogDocumentHoldsNoDatedMeasurement  guidelines/Backlog.md carries no `(measured YYYY-...)` figure
#   purity#theRationaleCompanionCarriesTheProvenance  guidelines/Backlog.why.md carries the moved issue numbers
#
# Usage: bash evidence/red-probe.sh [<xml-out>]
#   stdout: the human log   <xml-out> (default /dev/stdout): JUnit XML under the testsuite root name `purity`
set -u

here="$(cd "$(dirname "$0")" && pwd)"
root="$(git -C "$here" rev-parse --show-toplevel)"
norm="$root/guidelines/Backlog.md"
why="$root/guidelines/Backlog.why.md"

# The row's own token is a per-line `issue #[0-9]`; joining the lines catches a citation a writer split across
# two of them.
joined="$(tr '\n' ' ' < "$norm")"
citations=$(printf '%s' "$joined" | grep -oE 'issue[s]?[[:space:]]+#[0-9]+' | wc -l | tr -d '[:space:]')
measured=$(grep -oE '\(measured [0-9]{4}-' "$norm" | wc -l | tr -d '[:space:]')
why_refs=$(grep -oE 'issue #(874|938|911)' "$why" | wc -l | tr -d '[:space:]')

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
  record "theBacklogDocumentHoldsNoIssueCitation" ""
else
  record "theBacklogDocumentHoldsNoIssueCitation" \
    "Backlog.md names $citations issue citation(s); the normative layer holds none"
fi

if [ "$measured" -eq 0 ]; then
  record "theBacklogDocumentHoldsNoDatedMeasurement" ""
else
  record "theBacklogDocumentHoldsNoDatedMeasurement" \
    "Backlog.md carries $measured dated measurement(s); the normative layer holds none"
fi

if [ "$why_refs" -eq 3 ]; then
  record "theRationaleCompanionCarriesTheProvenance" ""
else
  record "theRationaleCompanionCarriesTheProvenance" \
    "Backlog.why.md carries $why_refs of the three moved issue citations (#874, #938, #911)"
fi

{
  printf '<?xml version="1.0" encoding="UTF-8"?>\n'
  printf '<testsuite name="purity" tests="%s" failures="%s" timestamp="%s">\n' \
    "${#names[@]}" "$failures" "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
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
