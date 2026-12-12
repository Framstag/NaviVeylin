#!/usr/bin/env bash
# capture-phone.sh — photograph one phone or tablet state into `store/<slot>/`.
#
# Usage:
#   tools/store/capture-phone.sh [--serial <id>] [--tablet] <state>
#   tools/store/capture-phone.sh [--serial <id>] [--tablet] --all
#   tools/store/capture-phone.sh --list
#
# One state per call, on purpose: the AVD boot, the 784 MB map download and the app's own state survive between calls,
# so a frame that came out wrong costs one state (`store/phone/04-route.jpg`) and never the whole run. The frame lands
# at the slot's own pixel size, converted to JPEG q92, and the contract (`store/manifest.json`) and the README
# thumbnails (`docs/store/`) are rebuilt with it.
#
# `--tablet` photographs the same states at the tablet slot's size and files each frame under BOTH tablet slots
# (`store/tablet-7/` and `store/tablet-10/`), which is what the owner's decision files one capture under two slots for.
#
# The display is set per call (`wm size`), so a state shot twice — once as a phone, once as a tablet — needs no second
# AVD. Nothing here installs, uninstalls or clears the package: the maps an AVD carries are the slowest thing to get
# back (`provision-phone-emulator`).
#
# The states are `tools/store/states-phone.txt`; a state name that file does not declare is refused before adb is
# touched.
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/store/lib.sh
. "$here/lib.sh"

serial=""
tablet=0
all=0
state=""
while [ $# -gt 0 ]; do
  case "$1" in
    --serial) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || store_die "--serial needs a value"; serial="$2"; shift ;;
    --tablet) tablet=1 ;;
    --all) all=1 ;;
    --list) store_states phone; exit 0 ;;
    -h|--help) sed -n '2,26p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) store_die "unknown option '$1'" ;;
    *) state="$1" ;;
  esac
  shift
done

[ -n "$serial" ] || serial="${ANDROID_SERIAL:-emulator-5580}"
slot=phone-portrait
[ "$tablet" -eq 0 ] || slot=tablet-7

store_require_slot "$slot"

# ── the device's own state ──────────────────────────────────────────────────────────────────────────────────
ui() { # a fresh hierarchy, or an empty string
  local n=0 out
  while [ "$n" -lt 5 ]; do
    n=$((n+1))
    out=$(adb -s "$serial" shell 'uiautomator dump $EXTERNAL_STORAGE/ui-store.xml >/dev/null 2>&1; cat $EXTERNAL_STORAGE/ui-store.xml 2>/dev/null' 2>/dev/null | tr -d '\r')
    case "$out" in *"<?xml"*) printf '%s\n' "$out"; return 0;; esac
    sleep 3
  done
  printf '%s\n' ""
  return 1
}

node_bounds() { # <xml> <attr> <value> → "[x1,y1][x2,y2]"
  printf '%s\n' "$1" | tr '<' '\n' \
    | grep -F "$2=\"$3\"" \
    | grep -oE 'bounds="\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]"' | head -1 | sed -E 's/bounds="(.*)"/\1/'
}

tap_bounds() { # '[x1,y1][x2,y2]'
  local b="$1" x1 y1 x2 y2
  x1=$(printf '%s' "$b" | sed -E 's/^\[([0-9]+),.*/\1/')
  y1=$(printf '%s' "$b" | sed -E 's/^\[[0-9]+,([0-9]+)\].*/\1/')
  x2=$(printf '%s' "$b" | sed -E 's/.*\[([0-9]+),[0-9]+\]$/\1/')
  y2=$(printf '%s' "$b" | sed -E 's/.*,([0-9]+)\]$/\1/')
  adb -s "$serial" shell input tap $(( (x1 + x2) / 2 )) $(( (y1 + y2) / 2 )) >/dev/null
}

tap_desc() { # <content-desc> — refused loudly: a silent miss costs a whole wrong frame
  local xml b
  xml=$(ui) || store_die "no UI hierarchy on $serial"
  b=$(node_bounds "$xml" content-desc "$1")
  [ -n "$b" ] || store_die "no node with content-desc=\"$1\" on the current screen"
  tap_bounds "$b"
}

focus_search_field() { # the search's own EditText, tapped by class so the placeholder's text is not required
  local xml b
  xml=$(ui) || return 1
  b=$(printf '%s\n' "$xml" | tr '<' '\n' | grep -F 'class="android.widget.EditText"' \
        | grep -oE 'bounds="\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]"' | head -1 | sed -E 's/bounds="(.*)"/\1/')
  [ -n "$b" ] || return 1
  tap_bounds "$b"
}

tap_text() { # <text>
  local xml b
  xml=$(ui) || store_die "no UI hierarchy on $serial"
  b=$(node_bounds "$xml" text "$1")
  [ -n "$b" ] || store_die "no node with text=\"$1\" on the current screen"
  tap_bounds "$b"
}

wait_text() { # <text> <10s units>
  local want="$1" tries="${2:-6}" i
  for i in $(seq 1 "$tries"); do
    if ui | tr '<' '\n' | grep -qF "text=\"$want\""; then return 0; fi
    sleep 4
  done
  store_die "text=\"$want\" never appeared on $serial"
}

app_reset() { # the known starting point: the map screen, day
  adb -s "$serial" shell am force-stop com.framstag.naviveylin >/dev/null
  adb -s "$serial" logcat -c >/dev/null 2>&1
  # Bochum city centre: the frames are photographed over a routable region with street-level detail, and the fix is
  # what makes the two route states a 2 km city route instead of a 20 km motorway one.
  adb -s "$serial" emu geo fix 7.2270 51.4795 >/dev/null 2>&1
  adb -s "$serial" shell am start -n com.framstag.naviveylin/com.naviveylin.MainActivity >/dev/null 2>&1
  local i
  for i in $(seq 1 22); do
    if ui | tr '<' '\n' | grep -qF 'content-desc="Search location"'; then return 0; fi
    sleep 4
  done
  store_die "the app never reached the map screen on $serial"
}

reset_view() { # the app restores the last viewport, so a state that shows the map behind a panel sets the level itself
  set_zoom 15
  wait_frame
}

wait_frame() { # the renderer publishes one line when a bitmap landed; a frame without one is an empty map
  local i
  for i in $(seq 1 15); do
    if adb -s "$serial" logcat -d -s MapCanvasVM 2>/dev/null | grep -q 'new bitmap'; then sleep 2; return 0; fi
    sleep 3
  done
  store_die "no frame landed on $serial (MapCanvasVM never reported a new bitmap)"
}

zoom_in() { # <times>
  local n="${1:-1}" i
  for i in $(seq 1 "$n"); do tap_desc "Zoom in"; sleep 2; done
  sleep 4
}

current_zoom() { # the zoom pill's own number, read from the dump
  ui | tr '<' '\n' | grep -oE 'text="[0-9]+"' | head -1 | sed -E 's/text="([0-9]+)"/\1/'
}

set_zoom() { # <target> — the app restores the last viewport, so the level is driven to a number, never assumed
  local want="$1" i z
  for i in $(seq 1 14); do
    z=$(current_zoom)
    [ -n "$z" ] || { sleep 3; continue; }
    [ "$z" = "$want" ] && { sleep 3; return 0; }
    if [ "$z" -gt "$want" ]; then tap_desc "Zoom out"; else tap_desc "Zoom in"; fi
    sleep 3
  done
  store_die "the map stayed at zoom $(current_zoom), not $want, on $serial"
}

# ── the states ─────────────────────────────────────────────────────────────────────────────────────────────
state_01_map() {
  app_reset
  # A town-scale level: street names and landuse legible, no single-colour patch — and a number the app's restored
  # viewport cannot make wrong.
  set_zoom 15
  wait_frame
}

tap_text_if() { # <text> → 0 when the node was there and was tapped
  local xml b
  xml=$(ui) || return 1
  b=$(node_bounds "$xml" text "$1")
  [ -n "$b" ] || return 1
  tap_bounds "$b"
}

tap_result_row() { # <prefix> — the search field carries the same text as the first result row, so the field is skipped
  local xml b
  xml=$(ui) || store_die "no UI hierarchy on $serial"
  b=$(printf '%s\n' "$xml" | tr '<' '\n' | grep -F "text=\"$1" \
        | grep -vF 'android.widget.EditText' \
        | grep -oE 'bounds="\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]"' | head -1 | sed -E 's/bounds="(.*)"/\1/')
  [ -n "$b" ] || store_die "no result row starting with \"$1\" on the current screen"
  tap_bounds "$b"
}

wait_text_prefix() { # <prefix> <10s units>
  local want="$1" tries="${2:-6}" i
  for i in $(seq 1 "$tries"); do
    if ui | tr '<' '\n' | grep -qF "text=\"$want"; then return 0; fi
    sleep 4
  done
  store_die "no text starting with \"$want\" appeared on $serial"
}

tap_desc_if() { # <content-desc> → 0 when the node was there and was tapped
  local xml b
  xml=$(ui) || return 1
  b=$(node_bounds "$xml" content-desc "$1")
  [ -n "$b" ] || return 1
  tap_bounds "$b"
}

state_02_search() {
  app_reset
  reset_view
  tap_desc "Search location"
  sleep 3
  # A second visit to the screen carries the previous query: the field's clear action is a content-desc node, and the
  # text is typed only into an empty field — a doubled query finds no result and reads as a broken search.
  tap_desc_if "Clear search" || true
  sleep 2
  focus_search_field || tap_text_if "Search location..." || store_die "the search field never took the focus on $serial"
  sleep 2
  adb -s "$serial" shell input text "Deutsches%sBergbau-Museum" >/dev/null
  wait_text "Places" 12
  # The list needs its rows: a frame of the search surface with an empty area under the tabs is not a screenshot of a
  # search. The rows arrive after the tabs do — and the wait must name the row's own suffix, because the search field
  # carries the bare query and would satisfy a bare-prefix wait before a single result is in.
  wait_text_prefix "Deutsches Bergbau-Museum - " 20
  sleep 4
  # BACK closes the IME first and leaves the result list standing; the frame carries no keyboard.
  adb -s "$serial" shell input keyevent 4 >/dev/null
  sleep 3
  wait_text_prefix "Deutsches Bergbau-Museum - " 10
}

state_03_route_panel() {
  state_02_search
  wait_text_prefix "Deutsches Bergbau-Museum - " 20
  tap_result_row "Deutsches Bergbau-Museum"
  wait_text "Calculate route" 10
  sleep 2
  tap_text "Calculate route"
  wait_text "Calculate" 10
  sleep 2
}

state_04_route() {
  state_03_route_panel
  tap_text "Calculate"
  sleep 10
  wait_frame
}

state_05_navigation() {
  state_04_route
  tap_text "Start Navigation"
  sleep 10
  # The overlay reads its ETA and remaining time off processed positions: a single fix leaves the frame carrying
  # "--:--", and the estimate appears once a short run of fixes has moved the session along the route.
  local i lon lat
  for i in $(seq 1 10); do
    lon=$(awk -v i=$i 'BEGIN{printf "%.5f", 7.2262 - i * 0.00014}')
    lat=$(awk -v i=$i 'BEGIN{printf "%.5f", 51.4812 + i * 0.00012}')
    adb -s "$serial" emu geo fix "$lon" "$lat" >/dev/null 2>&1
    sleep 5
  done
  wait_frame
}

run_state() { # <state>
  local state="$1" fn wrote rel
  store_require_state phone "$state"
  fn="state_$(printf '%s' "$state" | tr '-' '_')"
  store_size_device "$serial" "$slot" >/dev/null
  # A display resize re-lays-out the whole UI, and on a software renderer that outlasts the first tap: a state that
  # starts driving immediately photographs an ANR dialog instead of the app.
  sleep 12
  "$fn"
  wrote=$(store_shot "$serial" "$slot" "$state") || exit $?
  printf '%s\n' "$wrote"
  # One capture, two slots: the owner's decision files the tablet frames under both the 7-inch and the 10-inch slot.
  if [ "$tablet" -eq 1 ]; then
    rel=$(printf '%s\n' "$wrote" | sed -n 's/^WROTE //p')
    mkdir -p "$store_root/store/tablet-10"
    cp "$store_root/$rel" "$store_root/store/tablet-10/$(basename "$rel")" || store_die "cannot file $rel under the 10-inch tablet slot"
    store_rebuild "$store_root"
  fi
}

if [ "$all" -eq 1 ]; then
  # The list is read into an array first: an `adb` call inside the loop would otherwise consume the loop's stdin and
  # the run would stop after the first state that shells out.
  states=()
  while IFS=$'\t' read -r name _note; do
    [ -n "$name" ] || continue
    states+=("$name")
  done < <(store_states phone)
  for name in "${states[@]}"; do
    printf 'STATE %s\n' "$name"
    run_state "$name"
  done
else
  [ -n "$state" ] || store_die "no state given (tools/store/capture-phone.sh --list names them)"
  run_state "$state"
fi
