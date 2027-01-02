#!/usr/bin/env bash
# destination-term-probe.sh — is the navigation term `destination` claimed by a platform-package type?
#
# Item #1620. The glossary row `destination#entity` (home `feature/navigation`) declares its type surface as
# `Destination`. The only whole type declaration of that spelling is `DeepLinkResult.Destination` in
# `com.naviveylin.core.platform` — a `platform` package, and guideline `Glossary.md` §4 says only a coining kind
# (`concept`, `feature/<name>`) declares a term — so `tools/check-glossary.sh` refuses it with `misplaced-term`.
#
# This probe runs the check over the tree and requires no `misplaced-term` finding for `destination#entity`.
# It reads text only, writes one JUnit-shaped tally, runs no build and touches no document.
#
# Usage: destination-term-probe.sh [--root <dir>] [--out <file>]
# Exit:  0 no misplaced `destination#entity`; 1 there is one (the tally names it); 2 usage.
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=""
out=""
while [ $# -gt 0 ]; do
  case "$1" in
    --root) [ $# -ge 2 ] || { echo "destination-term-probe: --root needs a value" >&2; exit 2; }; root="$2"; shift 2 ;;
    --out)  [ $# -ge 2 ] || { echo "destination-term-probe: --out needs a value" >&2; exit 2; }; out="$2"; shift 2 ;;
    -h|--help) sed -n '2,11p' "$0"; exit 0 ;;
    *) echo "destination-term-probe: unknown argument '$1'" >&2; exit 2 ;;
  esac
done

# The default root is the tree that holds `tools/check-glossary.sh`, found by walking up rather than by a fixed
# depth: an archived change sits one directory deeper than an open one, so a fixed depth resolves to `openspec/`
# once the change is archived and the check then reads as missing. A `--root` still overrides it.
if [ -z "$root" ]; then
  root="$here"
  while [ "$root" != "/" ] && [ ! -f "$root/tools/check-glossary.sh" ]; do root=$(dirname "$root"); done
  [ -f "$root/tools/check-glossary.sh" ] || {
    echo "destination-term-probe: no tools/check-glossary.sh above $here — pass --root" >&2
    exit 2
  }
fi

case_name='glossary#theDestinationTermIsNotDeclaredByAPlatformType'
report=$(bash "$root/tools/check-glossary.sh" --json 2>/dev/null)
hits=$(printf '%s\n' "$report" | grep -c '"refusal":"misplaced-term".*"key":"destination#entity"')

ts=$(date -u +%Y-%m-%dT%H:%M:%SZ)
if [ "$hits" -eq 0 ]; then
  failures=0
  detail='no misplaced-term finding for destination#entity'
  code=0
else
  failures=1
  detail="misplaced-term finding for destination#entity (${hits})"
  code=1
fi

failure_el=''
if [ "$failures" -eq 1 ]; then failure_el="    <failure message=\"$detail\"/>"; fi

xml="<?xml version=\"1.0\" encoding=\"UTF-8\"?>
<testsuite name=\"glossary\" tests=\"1\" failures=\"$failures\" errors=\"0\" time=\"0\">
  <testcase classname=\"glossary\" name=\"${case_name#glossary#}\" time=\"0\">
$failure_el
  </testcase>
  <system-out>$detail
checked at $ts by evidence/destination-term-probe.sh</system-out>
</testsuite>"

printf '%s\n' "$xml"
if [ -n "$out" ]; then printf '%s\n' "$xml" > "$out"; fi
printf 'destination-term-probe: tests=1 failures=%s — %s (%s)\n' "$failures" "$detail" "$ts" >&2
exit "$code"
