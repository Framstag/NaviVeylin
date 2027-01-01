#!/usr/bin/env bash
# grype-currency.sh — whether the pinned scanner is older than the bound the row declares.
#
# The pin is the row's own `pin` object: the scanner's name, the version that is pinned and the day that version
# was released. It lives in the registry rather than in a file of its own, because the registry is committed and
# `tools/build-inputs.sh --check` must be able to pair a row's input with a producer the tree holds — a second
# file would be a second home for the same fact, and the workflow installs exactly this version, so pin and scan
# cannot disagree about which scanner measured the inventory.
#
# The measurement is the days since that release, so the row answers "how old is the advisory database our
# inventory is judged by" with no network call, no release feed and no binary. A pin that is missing, unreadable,
# or dated after the instant being measured is the third outcome with a named reason, never a quiet zero that
# reads as a fresh pin.
#
# Inputs (set by `run.sh`): SENSORS_ROW (or SENSORS_ID, resolved against the registry), SENSORS_THRESHOLD.
# `SENSORS_NOW`, an ISO-8601 instant or epoch seconds, is the instant the age is measured at — a case pins it to a
# fixed day and the runner leaves it unset, so the answer is today.
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/sensors/lib.sh
source "$here/../lib.sh"

row="${SENSORS_ROW:-}"
if [ -z "$row" ]; then
  # Outside `run.sh` — a case that runs this script directly — the row is still the registry's, so the pin has one
  # owner whichever way the script is started.
  registry="${SENSORS_REGISTRY:-${SENSORS_ROOT:-.}/tools/sensors/sensors.json}"
  row=$(jq -c --arg id "${SENSORS_ID:-}" '.rows[]? | select(.id == $id)' "$registry" 2>/dev/null || true)
fi

scanner=$(jq -r '.pin.scanner // empty' <<< "$row" 2>/dev/null || true)
version=$(jq -r '.pin.version // empty' <<< "$row" 2>/dev/null || true)
released=$(jq -r '.pin.released // empty' <<< "$row" 2>/dev/null || true)

unknown_fields='{"scanner":"unknown"}'
if [ -z "$scanner" ] || [ -z "$version" ] || [ -z "$released" ]; then
  sensors_emit_error "$unknown_fields" "row-pin-incomplete"
  exit 0
fi
fields=$(jq -nc --arg scanner "$scanner" '{scanner: $scanner}')
fingerprint=$(sensors_fingerprint "$fields" "scanner")

released_epoch=$(sensors_epoch "$released") || {
  sensors_emit_error "$fields" "unreadable-pin-release"
  exit 0
}
now_spec="${SENSORS_NOW:-}"
if [ -n "$now_spec" ]; then
  now=$(sensors_epoch "$now_spec") || {
    sensors_emit_error "$fields" "unreadable-instant"
    exit 0
  }
else
  now=$(date -u +%s)
fi
if [ "$now" -lt "$released_epoch" ]; then
  sensors_emit_error "$fields" "pin-dated-in-the-future"
  exit 0
fi

days=$(( (now - released_epoch) / 86400 ))
printf 'grype-currency: scanner=%s version=%s released=%s days=%s\n' \
  "$scanner" "$version" "$released" "$days" >&2

if sensors_compare "$days" "${SENSORS_THRESHOLD:-0}" greater-than; then
  sensors_emit "$fingerprint" "$days" violation "$fields" "" \
    "$scanner is past its currency bound" \
    "the pinned $scanner is $version, released $released — $days day(s) old against the row's bound"
else
  sensors_emit "$fingerprint" "$days" clear "$fields" "" \
    "$scanner is inside its currency bound" \
    "the pinned $scanner is $version, released $released — $days day(s) old against the row's bound"
fi
