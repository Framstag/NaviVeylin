#!/usr/bin/env bash
# pool-refusal-probe.sh — does the section that owns the gate's pool record the lever that was refused?
#
# Item #946: raising `LOOP_GATE_POOL_JOBS` above 4 was measured against the steps it could overlap and refused, and
# the refusal was recorded on the tracker only. This probe reads the body of `guidelines/Backlog.recipes.md` §7b —
# from its heading to the next `## ` heading — and requires the refusal, its issue and the profile's figures in it.
# It reads text only, writes one JUnit-shaped tally, runs no build and touches no document.
#
# Usage: pool-refusal-probe.sh [--root <dir>] [--out <file>]
# Exit:  0 the section records the refusal; 1 it does not (the tally says which token is absent); 2 usage.
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=""
out=""
while [ $# -gt 0 ]; do
  case "$1" in
    --root) [ $# -ge 2 ] || { echo "pool-refusal-probe: --root needs a value" >&2; exit 2; }; root="$2"; shift 2 ;;
    --out)  [ $# -ge 2 ] || { echo "pool-refusal-probe: --out needs a value" >&2; exit 2; }; out="$2"; shift 2 ;;
    -h|--help) sed -n '2,11p' "$0"; exit 0 ;;
    *) echo "pool-refusal-probe: unknown argument '$1'" >&2; exit 2 ;;
  esac
done

# The default root is the tree that holds `guidelines/`, found by walking up, not a fixed number of levels: an
# archived change sits one directory deeper than an open one, so a fixed depth resolves to `openspec/` once the
# change is archived and the section then reads as missing. A `--root` still overrides it.
if [ -z "$root" ]; then
  root="$here"
  while [ "$root" != "/" ] && [ ! -d "$root/guidelines" ]; do root=$(dirname "$root"); done
  [ -d "$root/guidelines" ] || {
    echo "pool-refusal-probe: no directory above $here holds guidelines/ — pass --root" >&2
    exit 2
  }
fi

section="guidelines/Backlog.recipes.md"
heading='## §7b'
case_name='guidelines/Backlog.recipes.md §7b / the refused pool'

block=$(awk -v heading="$heading" '
  index($0, heading) && !seen { seen = 1; next }
  seen { if ($0 ~ /^## /) exit; print }' "$root/$section")

tests=1
failures=0
missing=""
for token in '#946' 'raising the pool' '59 steps' '1 772' '1 540 s (87 %)' '54 s (3 %)'; do
  # `case`, not `printf | grep -q`: under `pipefail` the early-exiting grep leaves printf writing to a closed
  # pipe, and the token reads as absent or present depending on how fast that happens.
  case "$block" in
    *"$token"*) ;;
    *) missing="$missing '$token'" ;;
  esac
done

if [ -z "$block" ]; then
  failures=1
  detail='the section names no line in the file'
elif [ -n "$missing" ]; then
  failures=1
  detail="the section that owns the pool records no refused lever: missing$missing"
else
  detail=""
fi

if [ "$failures" -eq 0 ]; then
  cases="<testcase classname=\"pool-refusal\" name=\"$case_name\"/>"
else
  cases="<testcase classname=\"pool-refusal\" name=\"$case_name\"><failure message=\"$(printf '%s' "$detail" | sed 's/[&<>\"]/./g')\"/></testcase>"
fi

# The clock the tally carries: a tally with no time on it cannot be set apart from a later run of the same probe.
run=$(date -u +%Y-%m-%dT%H:%M:%SZ)

xml=$(printf '<testsuite name="pool-refusal" tests="%s" failures="%s" errors="0"><properties><property name="root" value="%s"/><property name="run" value="%s"/></properties>%s</testsuite>' \
  "$tests" "$failures" "$root" "$run" "$cases")

if [ -n "$out" ]; then printf '%s\n' "$xml" > "$out"; else printf '%s\n' "$xml"; fi
printf 'pool-refusal-probe: run %s\n' "$run"
printf 'pool-refusal-probe: tests=%s failures=%s%s\n' "$tests" "$failures" \
  "$( [ "$failures" -eq 0 ] || printf ' — %s' "$detail")"
[ "$failures" -eq 0 ]
