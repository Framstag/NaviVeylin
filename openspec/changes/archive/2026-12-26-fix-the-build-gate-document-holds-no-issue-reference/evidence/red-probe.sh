#!/usr/bin/env bash
# purity probe — the normative build-gate document holds no issue-number provenance.
#
#   purity#theBuildGateDocumentHoldsNoIssueCitation    guidelines/BuildGate.md names no `issue #N`
#   purity#theBuildGateDocumentNamesNoBareIssueNumber   guidelines/BuildGate.md carries no bare `**#N**` neighbour
#   purity#theRationaleCompanionCarriesTheProvenance    guidelines/BuildGate.why.md carries the issue numbers
#                                                       (the counter-case: it passes on HEAD too, so it proves the
#                                                       ruler reads both documents)
#
# Usage: bash evidence/red-probe.sh [<xml-out>]
#   stdout: the human log   <xml-out> (default /dev/stdout): JUnit XML under the testsuite root name `purity`
set -u

here="$(cd "$(dirname "$0")" && pwd)"
root="$(git -C "$here" rev-parse --show-toplevel)"
norm="$root/guidelines/BuildGate.md"
why="$root/guidelines/BuildGate.why.md"

# The row's own token is a per-line `issue #[0-9]`; joining the lines catches a citation a writer split across
# two of them (`(issue` / `  #1082)`), which the row cannot see.
joined="$(tr '\n' ' ' < "$norm")"
citations=$(printf '%s' "$joined" | grep -oE 'issue[s]?[[:space:]]+#[0-9]+' | wc -l | tr -d '[:space:]')
bare=$(grep -oE '\*\*#[0-9]+\*\*' "$norm" | wc -l | tr -d '[:space:]')
why_refs=$(grep -oE 'issue #[0-9]+' "$why" | wc -l | tr -d '[:space:]')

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
  record "theBuildGateDocumentHoldsNoIssueCitation" ""
else
  record "theBuildGateDocumentHoldsNoIssueCitation" \
    "BuildGate.md names $citations issue citation(s); the normative layer holds none"
fi

if [ "$bare" -eq 0 ]; then
  record "theBuildGateDocumentNamesNoBareIssueNumber" ""
else
  record "theBuildGateDocumentNamesNoBareIssueNumber" \
    "BuildGate.md carries $bare bare issue number(s) in bold"
fi

if [ "$why_refs" -ge 1 ]; then
  record "theRationaleCompanionCarriesTheProvenance" ""
else
  record "theRationaleCompanionCarriesTheProvenance" \
    "BuildGate.why.md carries no issue citation — the provenance did not land in the companion"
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
