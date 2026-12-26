#!/usr/bin/env bash
# docsize probe — three cases over the two guideline documents' byte counts and the carrier of section 8a.
#
#   docsize#thePhoneMapDocumentFitsItsBound              guidelines/UIPhoneMap.md costs <= 32000 bytes
#   docsize#thePaletteSectionMovedToTheStylingDocument  section 8a's heading is in MapStyling.md, not UIPhoneMap.md
#   docsize#theStylingDocumentFitsItsBound               guidelines/MapStyling.md costs <= 32000 bytes (the
#                                                        counter-case: it passes on HEAD too, so it proves the ruler
#                                                        reads both counts)
#
# Usage: bash evidence/red-probe.sh [<xml-out>]
#   stdout: the human log   <xml-out> (default /dev/stdout): JUnit XML under the testsuite root name `docsize`
set -u

here="$(cd "$(dirname "$0")" && pwd)"
root="$(git -C "$here" rev-parse --show-toplevel)"
bound=32000
pm="$root/guidelines/UIPhoneMap.md"
sty="$root/guidelines/MapStyling.md"

pm_bytes=$(wc -c < "$pm" | tr -d '[:space:]')
sty_bytes=$(wc -c < "$sty" | tr -d '[:space:]')
pm_sec=$(grep -c '^## 8a\.' "$pm" || true)
sty_sec=$(grep -c '^## 8a\.' "$sty" || true)

xml="${1:-/dev/stdout}"
failures=0
names=()
details=()
record() { # <name> <detail-or-empty>
  names+=("$1")
  details+=("$2")
  [ -n "$2" ] && failures=$((failures + 1)) || true
}

if [ "$pm_bytes" -le "$bound" ]; then
  record "thePhoneMapDocumentFitsItsBound" ""
else
  record "thePhoneMapDocumentFitsItsBound" "UIPhoneMap.md is $pm_bytes bytes, past the bound $bound"
fi

if [ "$sty_sec" -ge 1 ] && [ "$pm_sec" -eq 0 ]; then
  record "thePaletteSectionMovedToTheStylingDocument" ""
elif [ "$pm_sec" -ge 1 ]; then
  record "thePaletteSectionMovedToTheStylingDocument" "section 8a is still carried by UIPhoneMap.md"
else
  record "thePaletteSectionMovedToTheStylingDocument" "section 8a is not carried by MapStyling.md"
fi

if [ "$sty_bytes" -le "$bound" ]; then
  record "theStylingDocumentFitsItsBound" ""
else
  record "theStylingDocumentFitsItsBound" "MapStyling.md is $sty_bytes bytes, past the bound $bound"
fi

echo "docsize probe over $root"
echo "  UIPhoneMap.md bytes=$pm_bytes section8a=$pm_sec"
echo "  MapStyling.md bytes=$sty_bytes section8a=$sty_sec"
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
