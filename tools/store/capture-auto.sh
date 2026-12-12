#!/usr/bin/env bash
# capture-auto.sh — photograph one AAOS state into `store/aaos-portrait/` or `store/aaos-landscape/`.
#
# Usage:
#   tools/store/capture-auto.sh [--serial <id>] [--orientation portrait|landscape] <state>
#   tools/store/capture-auto.sh [--serial <id>] [--orientation portrait|landscape] --all
#   tools/store/capture-auto.sh --list
#
# The two slots are the profiles Google names for an AAOS listing — 800x1280 portrait and 1024x768 landscape — and
# Play accepts an AAOS screenshot only if it shows the generic system UI at one of them. This repo's own car AVD is
# 1080x600, which is neither, so the display is resized to the profile per call (`wm size`) and the frame is refused by
# `tools/check-store-assets.sh` if it is anything else.
#
# The car host draws its templates into a `SurfaceView`, so `uiautomator dump` returns the harness with empty texts
# (`guidelines/BuildNative.recipes.md` §10a). A state is therefore reached by OCR of the frame that was just taken, and
# confirmed from the app's own `Diag/SCREEN` / `Diag/HOST` lines rather than from a dump.
#
# Nothing here installs, uninstalls or clears the package.
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/store/lib.sh
. "$here/lib.sh"

serial=""
orientation="portrait"
all=0
state=""
while [ $# -gt 0 ]; do
  case "$1" in
    --serial) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || store_die "--serial needs a value"; serial="$2"; shift ;;
    --orientation) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || store_die "--orientation needs a value"; orientation="$2"; shift ;;
    --all) all=1 ;;
    --list) store_states auto; exit 0 ;;
    -h|--help) sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) store_die "unknown option '$1'" ;;
    *) state="$1" ;;
  esac
  shift
done

[ -n "$serial" ] || serial="${ANDROID_SERIAL:-emulator-5590}"
case "$orientation" in
  portrait) slot=aaos-portrait ;;
  landscape) slot=aaos-landscape ;;
  *) store_die "unknown orientation '$orientation' (portrait|landscape)" ;;
esac
store_require_slot "$slot"

car_app="com.framstag.naviveylin/androidx.car.app.activity.CarAppActivity"
pkg=com.framstag.naviveylin

# The car host's templates are pixels only: a tap is placed from OCR of the frame just taken, never from a remembered
# coordinate, and the node's own word is what the caller names.
ocr_centre() { # <png> <pattern> → "x y" of the centre of the matching line, or empty
  tesseract "$1" stdout -l eng --psm 11 tsv 2>/dev/null \
    | awk -F'\t' -v pat="$2" 'NR > 1 && tolower($12) ~ tolower(pat) && $11 + 0 > 5 {
        printf "%d %d\n", $7 + $9 / 2, $8 + $10 / 2; exit }'
}

shot_to_tmp() { # → the path of a temporary PNG of the current display
  local tmp
  tmp=$(mktemp "${TMPDIR:-/tmp}/store-ocr.XXXXXX.png") || store_die "cannot create a scratch file"
  adb -s "$serial" exec-out screencap -p > "$tmp" || store_die "screencap failed on $serial"
  [ -s "$tmp" ] || store_die "screencap produced no bytes on $serial"
  printf '%s\n' "$tmp"
}

car_reset() {
  adb -s "$serial" shell am force-stop "$pkg" >/dev/null
  adb -s "$serial" logcat -c >/dev/null 2>&1
  # The fix is inside the region the AVD carries, so the map draws streets instead of a blank field.
  adb -s "$serial" emu geo fix 1.5320 42.5070 >/dev/null 2>&1
  adb -s "$serial" shell am start -n "$car_app" >/dev/null 2>&1
  local i
  for i in $(seq 1 12); do
    # A live session is not the same as a connected host: `Diag/SESSION` is what proves the screen was created.
    if adb -s "$serial" logcat -d 2>/dev/null | grep -q 'Diag/SESSION'; then break; fi
    sleep 5
  done
  adb -s "$serial" logcat -d 2>/dev/null | grep -q 'Diag/SESSION' \
    || store_die "the car session never started on $serial (no Diag/SESSION line)"
  # The map surface warms behind the panel; the frame is taken only after the renderer has drawn the region.
  sleep 30
}

state_01_root() {
  car_reset
}

state_02_map() {
  state_01_root
  local tmp coords x y
  tmp=$(shot_to_tmp)
  coords=$(ocr_centre "$tmp" 'driving')
  rm -f "$tmp"
  [ -n "$coords" ] || store_die "no 'Free driving' row on the car root screen of $serial (OCR found none)"
  x=${coords%% *}; y=${coords##* }
  # The free-drive row hands the screen to the map, which is the frame's other half: the panel closes by itself.
  adb -s "$serial" shell input tap "$x" "$y" >/dev/null
  sleep 12
}

state_03_navigation() {
  car_reset
  # A deep link drives the session without the UI: the car build forwards it and navigation starts.
  adb -s "$serial" emu geo fix 1.5320 42.5070 >/dev/null 2>&1
  adb -s "$serial" shell am start -n "$pkg/com.naviveylin.DeepLinkActivity" \
      -a android.intent.action.VIEW -d "geo:42.5095,1.5450" >/dev/null 2>&1
  sleep 25
  adb -s "$serial" logcat -d 2>/dev/null | grep -q 'Diag/HOST' \
    || store_die "the car host never reported a navigation template on $serial"
}

run_state() { # <state>
  local state="$1" fn
  store_require_state auto "$state"
  fn="state_$(printf '%s' "$state" | tr '-' '_')"
  store_size_device "$serial" "$slot" >/dev/null
  "$fn"
  store_shot "$serial" "$slot" "$state"
}

if [ "$all" -eq 1 ]; then
  states=()
  while IFS=$'\t' read -r name _note; do
    [ -n "$name" ] || continue
    states+=("$name")
  done < <(store_states auto)
  for name in "${states[@]}"; do
    printf 'STATE %s\n' "$name"
    run_state "$name"
  done
else
  [ -n "$state" ] || store_die "no state given (tools/store/capture-auto.sh --list names them)"
  run_state "$state"
fi
