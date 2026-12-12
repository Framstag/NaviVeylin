#!/usr/bin/env bash
# tools/store/lib.sh — the shared half of the store capture: the slot table, the frame writer, the manifest and the
# thumbnails. `tools/store/capture-phone.sh` and `tools/store/capture-auto.sh` are the two front ends; both call
# `store_shot` and nothing else writes a frame.
#
# Design: one row per slot in `tools/store/slots.tsv` is the only place a pixel size is written, so a capture cannot
# photograph one size and a check accept another. Every frame lands at `store/<slot>/<NN>-<state>.jpg` (JPEG q92 —
# the format Play's own help names for screenshots), the contract `store/manifest.json` is rebuilt from the tree
# after every shot, and one 400 px thumbnail per frame is written under `docs/store/`.
#
# Nothing here re-provisions a device: no uninstall, no `pm clear`, no `-wipe-data`. The maps an AVD carries are
# 784 MB of download (`provision-phone-emulator`), and a capture that loses them costs an hour.
#
# Usage (sourced, not run):
#   . tools/store/lib.sh
#   store_slot <slot>            → WIDTH HEIGHT DIR MIN_FRAMES on stdout, one line
#   store_states <device>        → the state names a capture script declares, one per line
#   store_size_device <serial> <slot>          set the display to the slot's size (resumable, per call)
#   store_shot <serial> <slot> <state>         capture, verify the size, write the JPEG, rebuild contract + thumbs
#   store_rebuild <root>                       rebuild store/manifest.json and docs/store/ from the tree
#   store_require_state <device> <state>       refuse a state the device script does not declare

set -uo pipefail

store_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
store_slots="$store_root/tools/store/slots.tsv"

store_die() { printf '%s\n' "store: $*" >&2; exit 2; }

# The slot table's one reader. A row is `slot<TAB>dir<TAB>width<TAB>height<TAB>min<TAB>profile`; `#` starts a comment
# line and is never a row.
store_slot() { # <slot> → dir width height min profile
  awk -F'\t' -v want="$1" '
    /^[[:space:]]*#/ { next }
    NF < 6 { next }
    $1 == want { print $2 "\t" $3 "\t" $4 "\t" $5 "\t" $6; found = 1; exit }
    END { if (!found) exit 3 }
  ' "$store_slots"
}

store_slot_names() {
  awk -F'\t' '/^[[:space:]]*#/ { next } NF >= 6 { print $1 }' "$store_slots"
}

store_require_slot() { # <slot>
  store_slot "$1" >/dev/null || store_die "unknown slot '$1' (the slot table is tools/store/slots.tsv)"
}

# The slot's display size, expressed as the density the frames are photographed at. A slot row carries pixels only;
# the density is what makes the same slot read as a phone or as a tablet to the app, and it is derived from the
# width so a new slot row needs no second number.
store_density() { # <width> → dpi
  case "$1" in
    1080) echo 420 ;;   # phone: 411 dp wide, the Pixel row this project drives
    1440) echo 320 ;;   # 10-inch tablet: 720 dp wide
    800)  echo 160 ;;   # AAOS portrait profile: 800 dp wide, the car convention
    1024) echo 160 ;;   # AAOS landscape profile
    *)    echo 320 ;;
  esac
}

store_size_device() { # <serial> <slot>
  local serial="$1" slot="$2" row dir w h
  store_require_slot "$slot"
  row=$(store_slot "$slot")
  dir=$(printf '%s' "$row" | cut -f1)
  w=$(printf '%s' "$row" | cut -f2)
  h=$(printf '%s' "$row" | cut -f3)
  adb -s "$serial" shell wm size "${w}x${h}" >/dev/null || store_die "cannot set the display to ${w}x${h} on $serial"
  adb -s "$serial" shell wm density "$(store_density "$w")" >/dev/null 2>&1 || true
  printf '%s\t%s\t%s\n' "$dir" "$w" "$h"
}

# A frame is written once and never edited by hand: the size is read back from the bytes that landed, so a capture
# that photographed a different display than the slot names refuses here instead of publishing a wrong frame.
store_shot() { # <serial> <slot> <state>
  local serial="$1" slot="$2" state="$3"
  local row dir w h min tmp out got
  store_require_slot "$slot"
  row=$(store_slot "$slot")
  dir=$(printf '%s' "$row" | cut -f1)
  w=$(printf '%s' "$row" | cut -f2)
  h=$(printf '%s' "$row" | cut -f3)
  min=$(printf '%s' "$row" | cut -f4)

  tmp=$(mktemp "${TMPDIR:-/tmp}/store-shot.XXXXXX.png") || store_die "cannot create a scratch file"
  adb -s "$serial" exec-out screencap -p > "$tmp" || { rm -f "$tmp"; store_die "screencap failed on $serial"; }
  [ -s "$tmp" ] || { rm -f "$tmp"; store_die "screencap produced no bytes on $serial"; }
  got=$(identify -format '%w %h' "$tmp[0]" 2>/dev/null) || { rm -f "$tmp"; store_die "the capture is not a readable image"; }
  if [ "$got" != "$w $h" ]; then
    rm -f "$tmp"
    store_die "the capture is $got but slot '$slot' is ${w}x${h}: set the display with store_size_device before shooting"
  fi

  mkdir -p "$store_root/$dir"
  out="$store_root/$dir/$(printf '%02d' "$(printf '%s' "$state" | sed 's/^\([0-9]*\).*/\1/')")-$(printf '%s' "$state" | sed 's/^[0-9]*-//').jpg"
  convert "$tmp" -quality 92 "$out" || { rm -f "$tmp"; store_die "cannot write $out"; }
  rm -f "$tmp"
  printf 'WROTE %s\n' "${out#"$store_root"/}"
  store_rebuild "$store_root"
}

store_thumbs() { # <root>
  local root="$1" frame slot base
  mkdir -p "$root/docs/store"
  while IFS= read -r frame; do
    [ -n "$frame" ] || continue
    slot=$(basename "$(dirname "$frame")")
    base=$(basename "$frame" .jpg)
    convert "$frame" -resize 400x -strip "$root/docs/store/$slot-$base.png" \
      || store_die "cannot write the thumbnail for ${frame#"$root"/}"
  done < <(find "$root/store" -mindepth 2 -maxdepth 2 -type f -name '*.jpg' 2>/dev/null | sort)
}

# The manifest is derived, never authored: a frame without an entry and an entry without a frame are both refused by
# `tools/check-store-assets.sh`, so the two are rebuilt from the tree in one pass and are never edited apart.
store_rebuild() { # <root>
  local root="$1" slot dir w h min frames json rows
  store_thumbs "$root"
  rows=$(mktemp "${TMPDIR:-/tmp}/store-manifest.XXXXXX") || store_die "cannot create a scratch file"
  : > "$rows"
  while IFS= read -r slot; do
    [ -n "$slot" ] || continue
    read -r dir w h min _rest <<< "$(store_slot "$slot" | tr '\t' ' ')"
    while IFS= read -r frame; do
      [ -n "$frame" ] || continue
      jq -n \
        --arg slot "$slot" \
        --arg file "${frame#"$root"/}" \
        --arg state "$(basename "$frame" .jpg | sed 's/^[0-9]*-//')" \
        --arg sha256 "$(sha256sum "$frame" | cut -d' ' -f1)" \
        --argjson width "$w" --argjson height "$h" \
        '{slot:$slot, file:$file, state:$state, width:$width, height:$height, sha256:$sha256}' >> "$rows"
    done < <(find "$root/$dir" -maxdepth 1 -type f -name '*.jpg' 2>/dev/null | sort)
  done < <(store_slot_names)
  json=$(jq -s '{contract: "store/manifest.json — rebuilt by tools/store/lib.sh store_rebuild; checked by tools/check-store-assets.sh",
                 frames: .}' "$rows")
  rm -f "$rows"
  printf '%s\n' "$json" > "$root/store/manifest.json"
}

store_states() { # <device: phone|auto> → the state names the front end declares
  local device="$1" f
  f="$store_root/tools/store/states-$device.txt"
  [ -f "$f" ] || store_die "no state list at ${f#"$store_root"/}"
  awk '!/^[[:space:]]*#/ && NF { print $1 "\t" substr($0, index($0, $2)) }' "$f"
}

store_require_state() { # <device> <state>
  store_states "$1" | cut -f1 | grep -qx -- "$2" \
    || store_die "unknown state '$2' for the $1 capture (declared: $(store_states "$1" | cut -f1 | tr '\n' ' '))"
}

store_state_note() { # <device> <state> → the one-line description the state list carries
  store_states "$1" | awk -F'\t' -v want="$2" '$1 == want { print $2 }'
}
