#!/usr/bin/env bash
# device-surface-probe.sh — the one case this delta owes, run against a tree, as a JUnit-shaped tally (issue #1748).
#
# Usage: device-surface-probe.sh [--root <tree>] [--out <file>]
#
# On the base commit the case is red: a `category/car` item is offered on a host whose device answered, so a
# child spends its cycle on a device that cannot serve it (`prescreen: needs-device` after 177 s, issue #1748).
# It is green once the pre-screen reads the surface the project's probe reported beside its exit status.
#
# The run's own slot filter is cleared for the case: the case's own tree decides which categories exist, never
# the run that started the probe (`LOOP_SLOT_CATEGORIES`, `tools/loop/prescreen.sh:388`).
set -uo pipefail

root=$(pwd)
out=""
while [ $# -gt 0 ]; do
  case "$1" in
    --root) root=$2; shift 2 ;;
    --out) out=$2; shift 2 ;;
    *) printf 'device-surface-probe: unknown argument %s\n' "$1" >&2; exit 2 ;;
  esac
done

case_name='prescreen#aDeviceWithoutTheItemsSurfaceIsNoWork'
log=$(mktemp)
( cd "$root" && LOOP_SLOT_CATEGORIES= bash tools/loop/tests/loop-selftest.sh --case "$case_name" ) >"$log" 2>&1
status=$?
if [ "$status" -eq 0 ]; then failures=0; else failures=1; fi
now=$(date -u +%Y-%m-%dT%H:%M:%SZ)
message=$(tail -n 1 "$log" | sed 's/["&<>]/ /g')

printf 'device-surface-probe: run %s\n' "$now" >&2
printf 'device-surface-probe: tests=1 failures=%s — %s\n' "$failures" "$message" >&2

failure=""
[ "$failures" -eq 0 ] || failure="<failure message=\"$message\"/>"
xml="<testsuite name=\"device-surface\" tests=\"1\" failures=\"$failures\" errors=\"0\"><properties><property name=\"root\" value=\"$root\"/><property name=\"run\" value=\"$now\"/></properties><testcase classname=\"device-surface\" name=\"$case_name\">$failure</testcase></testsuite>"
if [ -n "$out" ]; then printf '%s\n' "$xml" > "$out"; else printf '%s\n' "$xml"; fi
rm -f "$log"
exit "$failures"
