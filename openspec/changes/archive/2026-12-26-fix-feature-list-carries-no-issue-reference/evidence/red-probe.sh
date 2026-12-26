#!/usr/bin/env bash
# docpurity probe — the tracker provenance the normative feature-list document carries.
#
#   docpurity#theFeatureListDocumentHoldsNoIssueCitation   guidelines/FeatureList.md names no `issue #N`
#   docpurity#theMovedProvenanceIsInTheRecipesCompanion    the two moved issue numbers are in FeatureList.recipes.md
#   docpurity#theRulerFindsAnIssueReference                the probe's own ruler is not vacuous (the counter-case:
#                                                          it passes on HEAD too, so a green run cannot come from a
#                                                          pattern that never matches)
#
# Usage: bash evidence/red-probe.sh [<xml-out>]
#   stdout: the human log   <xml-out> (default /dev/stdout): JUnit XML under the testsuite root name `docpurity`
set -u

here="$(cd "$(dirname "$0")" && pwd)"
root="$(git -C "$here" rev-parse --show-toplevel)"
base="$root/guidelines/FeatureList.md"
recipes="$root/guidelines/FeatureList.recipes.md"
moved=(926 914)

base_hits=$(grep -cE 'issue #[0-9]+' "$base" || true)
recipes_hits=$(grep -cE 'issue #[0-9]+' "$recipes" 2>/dev/null || true)
missing=""
for n in "${moved[@]}"; do
  grep -qE "issue #$n\b" "$recipes" 2>/dev/null || missing="${missing}${missing:+, }#$n"
done
sample_hits=$(printf 'x (issue #1)\n' | grep -cE 'issue #[0-9]+' || true)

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
  record "theFeatureListDocumentHoldsNoIssueCitation" ""
else
  record "theFeatureListDocumentHoldsNoIssueCitation" "FeatureList.md carries $base_hits issue reference(s)"
fi

if [ -z "$missing" ] && [ "$recipes_hits" -ge 1 ]; then
  record "theMovedProvenanceIsInTheRecipesCompanion" ""
else
  record "theMovedProvenanceIsInTheRecipesCompanion" "FeatureList.recipes.md lacks ${missing:-any issue reference}"
fi

if [ "$sample_hits" -eq 1 ]; then
  record "theRulerFindsAnIssueReference" ""
else
  record "theRulerFindsAnIssueReference" "the ruler matched $sample_hits of 1 synthetic sample line(s)"
fi

{
  printf '<?xml version="1.0" encoding="UTF-8"?>\n'
  printf '<testsuite name="docpurity" tests="%d" failures="%d">\n' "${#names[@]}" "$failures"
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
