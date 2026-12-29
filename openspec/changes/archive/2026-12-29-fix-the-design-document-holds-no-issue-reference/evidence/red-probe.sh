#!/usr/bin/env bash
# docpurity probe — the normative Design document holds no issue-number provenance.
#
#   docpurity#theDesignDocumentCarriesNoIssueReference   guidelines/Design.md names no `issue #N`
#   docpurity#theRationaleCompanionCarriesTheProvenance  guidelines/Design.why.md carries issue #1195 under a §12
#                                                         anchor
#   docpurity#theHandleRuleSurvivesInTheDesignDocument   guidelines/Design.md keeps the handle rule's statement
#                                                         (the counter-case: it passes on HEAD too)
#
# Usage: bash evidence/red-probe.sh [<xml-out>]
#   stdout: the human log   <xml-out> (default /dev/stdout): JUnit XML under the testsuite root name `docpurity`
set -u

here="$(cd "$(dirname "$0")" && pwd)"
root="$(git -C "$here" rev-parse --show-toplevel)"
base="$root/guidelines/Design.md"
why="$root/guidelines/Design.why.md"

# Join lines so a citation a writer split across two lines is still counted.
joined="$(tr '\n' ' ' < "$base" | tr -s ' ')"
citations=$(printf '%s' "$joined" | grep -oE 'issue[s]?[[:space:]]+#[0-9]+' | wc -l | tr -d '[:space:]')
rule_kept=0
printf '%s' "$joined" | grep -q 'the rule holds whether the traversal happened to drain or not' && rule_kept=1
provenance=0
if [ -f "$why" ] && grep -q '^## §12 ' "$why" && grep -q 'issue #1195' "$why"; then
  provenance=1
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
  record "theDesignDocumentCarriesNoIssueReference" ""
else
  record "theDesignDocumentCarriesNoIssueReference" \
    "Design.md names $citations issue citation(s); the normative layer holds none"
fi

if [ "$provenance" -eq 1 ]; then
  record "theRationaleCompanionCarriesTheProvenance" ""
else
  record "theRationaleCompanionCarriesTheProvenance" \
    "Design.why.md carries no issue #1195 under a §12 anchor"
fi

if [ "$rule_kept" -eq 1 ]; then
  record "theHandleRuleSurvivesInTheDesignDocument" ""
else
  record "theHandleRuleSurvivesInTheDesignDocument" \
    "Design.md no longer states the handle rule's refusal path"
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
