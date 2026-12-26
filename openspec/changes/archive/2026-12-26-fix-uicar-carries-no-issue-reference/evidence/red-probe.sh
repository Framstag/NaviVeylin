#!/usr/bin/env bash
# docpurity probe — three cases over the issue reference the normative car document carries.
#
#   docpurity#theUICarDocumentCarriesNoIssueReference  guidelines/UICar.md carries no `issue #N` reference
#   docpurity#theIssueRationaleIsInTheCompanion        the moved rationale is stated in guidelines/UICar.why.md
#   docpurity#theCarWaitRuleStays                      the car wait rule statement stays in UICar.md (the
#                                                       counter-case: it passes on HEAD too, so it proves the
#                                                       ruler reads both files and that only the issue
#                                                       reference is refused)
#
# Usage: bash evidence/red-probe.sh [<xml-out>]
#   stdout: the human log   <xml-out> (default /dev/stdout): JUnit XML under the testsuite root name `docpurity`
set -u

here="$(cd "$(dirname "$0")" && pwd)"
root="$(git -C "$here" rev-parse --show-toplevel)"
base="$root/guidelines/UICar.md"
companion="$root/guidelines/UICar.why.md"

base_hits=$(grep -Ec 'issue #[0-9]' "$base" || true)
missing=""
for t in 'Issue #995' 'FavoriteRepository.init'; do
  grep -qF "$t" "$companion" || missing="${missing}${missing:+, }$t"
done
rule=$(grep -c "The row's other deadline is the observation itself" "$base" || true)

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
  record "theUICarDocumentCarriesNoIssueReference" ""
else
  record "theUICarDocumentCarriesNoIssueReference" "UICar.md carries $base_hits issue reference(s)"
fi

if [ -z "$missing" ]; then
  record "theIssueRationaleIsInTheCompanion" ""
else
  record "theIssueRationaleIsInTheCompanion" "UICar.why.md lacks $missing"
fi

if [ "$rule" -ge 1 ]; then
  record "theCarWaitRuleStays" ""
else
  record "theCarWaitRuleStays" "UICar.md lacks the row's other-deadline rule statement"
fi

for i in "${!names[@]}"; do
  if [ -n "${details[$i]}" ]; then
    printf 'FAIL  docpurity#%s — %s\n' "${names[$i]}" "${details[$i]}"
  else
    printf 'PASS  docpurity#%s\n' "${names[$i]}"
  fi
done

{
  printf '<?xml version="1.0" encoding="UTF-8"?>\n'
  printf '<testsuite name="docpurity" tests="%d" failures="%d">\n' "${#names[@]}" "$failures"
  for i in "${!names[@]}"; do
    if [ -n "${details[$i]}" ]; then
      printf '  <testcase classname="docpurity" name="%s"><failure message="%s"></failure></testcase>\n' \
        "${names[$i]}" "${details[$i]}"
    else
      printf '  <testcase classname="docpurity" name="%s"></testcase>\n' "${names[$i]}"
    fi
  done
  printf '</testsuite>\n'
} > "$xml"

[ "$failures" -eq 0 ]
