#!/usr/bin/env bash
# pr-open-count.sh — where the pipeline's request count reads its bound (issue #1629).
#
# The count is the row `pr-open-count`'s reading, and its bound is the ceiling the run itself declares
# (`LOOP_MAX_IN_FLIGHT`, `tools/loop/loop.conf`) — the number above which the run stops opening requests. The row's
# registry entry cannot carry that number: the engine requires a numeric `threshold` per row and compares against
# that field (`tools/sensors/run.sh`), so a copy in `sensors.json` was a second declaration of one quantity, and the
# copy read 5 while the run's ceiling read 20 — a row firing on a count the run had already authorised.
#
# The engine names no project value (`tools/check-portability.sh` scans `tools/issues`, `tools/sensors` and
# `tools/loop` whole), so the reader lives here, outside all three, beside the project's other adapters
# (`tools/loop-quota.sh` is the same shape and names the same rule). What it does is one reading and one hand-over:
# it takes the ceiling from the profile and runs the engine's own condition script with that ceiling as
# `SENSORS_THRESHOLD`. The comparison, the fingerprint and the claim stay in the engine (one mechanism), and the
# finding names the bound it compared, so the item a reading files carries the number the run declares.
#
# A ceiling it cannot read is the engine's third outcome and never a pass: a bound nobody could read is exactly the
# state that let the copy drift in the first place.
#
# Inputs (set by `run.sh`): SENSORS_ID, SENSORS_ROOT, SENSORS_NOW, SENSORS_CONDITIONS.
# `LOOP_CONF` points at another profile — the seam the loop's own self-test uses, and what a case uses to read a
# raised ceiling.
set -uo pipefail
root="${SENSORS_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
engine="$root/tools/sensors"
# shellcheck source=tools/sensors/lib.sh
source "$engine/lib.sh"

conf="${LOOP_CONF:-$root/tools/loop/loop.conf}"
ceiling=""
# The profile is plain assignments (`tools/loop/lib.sh` sources the same file), so one subshell reads the key and
# nothing else: an inherited value is dropped first, and the file's own default decides when it names none.
if [ -f "$conf" ]; then
  ceiling=$( (unset LOOP_MAX_IN_FLIGHT; . "$conf" >/dev/null 2>&1; printf '%s' "${LOOP_MAX_IN_FLIGHT:-}") )
fi
case "$ceiling" in
  ''|*[!0-9]*) sensors_emit_error '{"scope":"pipeline"}' "no-numeric-ceiling"; exit 0 ;;
esac

export SENSORS_THRESHOLD="$ceiling"
exec bash "$engine/conditions/pipeline.sh"
