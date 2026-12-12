#!/usr/bin/env bash
# check-store-assets.sh — is the committed store set publishable?
#
# The Google Play listing is published from images, and nothing in this tree used to read them: a frame of the wrong
# size, a frame narrower than Play's floor, a slot below its minimum count, a manifest that disagrees with the tree and
# a thumbnail that was never regenerated all reach a store listing that refuses them at upload time — or, worse when a
# frame is merely too wide, accepts a set nobody re-measured. This check reads the committed bytes and answers that.
#
# What it reads, and from where:
#   tools/store/slots.tsv      the slot table, the ONE place a slot's pixel size and minimum count is written
#   store/<slot>/*.jpg         the committed frames (JPEG, the slot's own size)
#   store/manifest.json        the contract `tools/store/lib.sh store_rebuild` derives from the tree
#   docs/store/*.png           one 400 px thumbnail per frame, for the README
#   store/icon-512.png         Play's app icon, 512x512
#   store/feature-graphic.png  Play's feature graphic, 1024x500
#
# The rules are Play's, not this project's taste:
#   - a screenshot is at least 320 px and at most 3840 px on either edge;
#   - its aspect ratio is between 1:2 and 2:1 (the 1080x2400 AVD this project drives is 2.22:1 and is refused here,
#     which is why the phone capture sets the display to the slot's own 1080x1920);
#   - a slot carries at least the minimum count the slot table names — Google's floor for the slot, so an AAOS
#     listing carries its 2 portrait and 2 landscape frames of the generic system UI;
#   - the AAOS slots are the two profiles Google names (800x1280, 1024x768). This repo's car AVD is 1080x600 and is
#     not one of them, so a frame photographed there cannot be filed under an AAOS slot.
#
# Usage: check-store-assets.sh [--root <dir>] [--json] [--help]
# Exit:  0 every rule holds; 1 a refusal (the verdict line, one detail line per refusal); 2 usage, or a slot table
#        that cannot be read at all.
#
# The verdict is one line, whatever the counts, because a reader scans for `ok` or `refused` first:
#   STORE-ASSETS: ok slots=5 frames=18 thumbnails=18
#   STORE-ASSETS: refused frames=2 slots=0 manifest=1 thumbnails=0 brand=0
set -uo pipefail

me=check-store-assets
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$script_dir/.." && pwd)
json=0
while [ $# -gt 0 ]; do
  case "$1" in
    --root) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: --root needs a value\n' "$me" >&2; exit 2; }; root=$(cd "${2:-}" 2>/dev/null && pwd) || { printf '%s: --root %s is not a directory\n' "$me" "${2:-}" >&2; exit 2; }; shift 2 ;;
    --json) json=1; shift ;;
    -h|--help) sed -n '2,36p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) printf '%s: unknown argument %s\n' "$me" "$1" >&2; exit 2 ;;
  esac
done

command -v jq >/dev/null 2>&1 || { printf '%s: jq is required\n' "$me" >&2; exit 2; }
command -v identify >/dev/null 2>&1 || { printf '%s: ImageMagick identify is required\n' "$me" >&2; exit 2; }

table="$root/tools/store/slots.tsv"
[ -f "$table" ] || { printf '%s: no slot table at %s\n' "$me" "${table#"$root"/}" >&2; exit 2; }

frames_bad=0; slots_bad=0; manifest_bad=0; thumbs_bad=0; brand_bad=0
detail() { printf '  %s\n' "$*" >&2; }
count_of() { case "$1" in frames) echo "$frames_bad";; slots) echo "$slots_bad";; manifest) echo "$manifest_bad";; thumbnails) echo "$thumbs_bad";; brand) echo "$brand_bad";; esac; }

frame_count=0
thumb_count=0
slot_names=()
slot_dirs=()
manifest_files="$(mktemp "${TMPDIR:-/tmp}/store-manifest-files.XXXXXX")" || exit 2
tree_files="$(mktemp "${TMPDIR:-/tmp}/store-tree-files.XXXXXX")" || exit 2
trap 'rm -f "$manifest_files" "$tree_files"' EXIT

# The screenshot rule is one arithmetic on the bytes that landed: a frame is refused here, never trusted from the
# name of the file or the slot it sits in.
check_frame() { # <frame path> <expected w> <expected h> <slot>
  local f="$1" ew="$2" eh="$3" slot="$4" got fmt w h
  got=$(identify -format '%m %w %h' "$f[0]" 2>/dev/null) || { frames_bad=$((frames_bad+1)); detail "frame-unreadable ${f#"$root"/}"; return; }
  fmt=${got%% *}; got=${got#* }; w=${got%% *}; h=${got##* }
  frame_count=$((frame_count+1))
  case "$fmt" in
    JPEG) ;;
    *) frames_bad=$((frames_bad+1)); detail "frame-not-jpeg ${f#"$root"/} is $fmt" ;;
  esac
  if [ "$w" != "$ew" ] || [ "$h" != "$eh" ]; then
    frames_bad=$((frames_bad+1)); detail "frame-wrong-size ${f#"$root"/} is ${w}x${h}, slot '$slot' is ${ew}x${eh}"
  fi
  if [ "$w" -lt 320 ] || [ "$h" -lt 320 ] || [ "$w" -gt 3840 ] || [ "$h" -gt 3840 ]; then
    frames_bad=$((frames_bad+1)); detail "frame-outside-bounds ${f#"$root"/} is ${w}x${h}, Play holds 320..3840 px on an edge"
  fi
  # 2:1 and 1:2 — the ceiling Play publishes for a screenshot, compared without a float.
  if [ "$w" -gt $((h * 2)) ]; then
    frames_bad=$((frames_bad+1)); detail "frame-too-wide ${f#"$root"/} is ${w}x${h}, Play holds at most 2:1"
  fi
  if [ "$h" -gt $((w * 2)) ]; then
    frames_bad=$((frames_bad+1)); detail "frame-too-tall ${f#"$root"/} is ${w}x${h}, Play holds at most 1:2"
  fi
}

# ── the slots and their frames ───────────────────────────────────────────────────────────────────────────────
while IFS=$'\t' read -r slot dir w h min profile; do
  case "$slot" in ''|'#'*) continue;; esac
  [ -n "${h:-}" ] || continue
  slot_names+=("$slot")
  slot_dirs+=("$dir")
  if [ ! -d "$root/$dir" ]; then
    slots_bad=$((slots_bad+1)); detail "slot-missing $dir (declared by '$slot' in tools/store/slots.tsv)"; continue
  fi
  n=0
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    n=$((n+1))
    printf '%s\n' "${f#"$root"/}" >> "$tree_files"
    check_frame "$f" "$w" "$h" "$slot"
  done < <(find "$root/$dir" -maxdepth 1 -type f -name '*.jpg' | sort)
  # A file of another format in a slot directory is a frame nobody converted — named, not silently ignored.
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    frames_bad=$((frames_bad+1)); detail "frame-not-a-jpeg-file ${f#"$root"/} (a slot holds *.jpg)"
  done < <(find "$root/$dir" -maxdepth 1 -type f ! -name '*.jpg' | sort)
  if [ "$n" -lt "$min" ]; then
    slots_bad=$((slots_bad+1)); detail "slot-below-minimum $dir holds $n of the $min frames '$slot' requires"
  fi
done < "$table"

if [ "${#slot_names[@]}" -eq 0 ]; then
  printf '%s: the slot table names no slot\n' "$me" >&2
  exit 2
fi

# ── the manifest and the tree agree in both directions ──────────────────────────────────────────────────────
manifest="$root/store/manifest.json"
if [ ! -f "$manifest" ]; then
  manifest_bad=$((manifest_bad+1)); detail "manifest-missing store/manifest.json"
else
  jq -e . "$manifest" >/dev/null 2>&1 || { manifest_bad=$((manifest_bad+1)); detail "manifest-unreadable store/manifest.json is not JSON"; }
  if jq -e . "$manifest" >/dev/null 2>&1; then
    jq -r '.frames[]? | [.file, .width, .height, .sha256] | @tsv' "$manifest" > "$manifest_files"
    while IFS=$'\t' read -r file mw mh sha; do
      [ -n "$file" ] || continue
      if [ ! -f "$root/$file" ]; then
        manifest_bad=$((manifest_bad+1)); detail "manifest-entry-without-frame $file"
        continue
      fi
      got_sha=$(sha256sum "$root/$file" | cut -d' ' -f1)
      if [ "$got_sha" != "$sha" ]; then
        manifest_bad=$((manifest_bad+1)); detail "manifest-digest-mismatch $file (the bytes changed and the contract was not rebuilt)"
      fi
      got_size=$(identify -format '%w %h' "$root/$file[0]" 2>/dev/null)
      if [ "$got_size" != "$mw $mh" ]; then
        manifest_bad=$((manifest_bad+1)); detail "manifest-size-mismatch $file says ${mw}x${mh}, the bytes are $got_size"
      fi
    done < "$manifest_files"
    while IFS= read -r file; do
      [ -n "$file" ] || continue
      grep -qxF "$file" <(cut -f1 "$manifest_files") || { manifest_bad=$((manifest_bad+1)); detail "frame-not-in-manifest $file"; }
    done < "$tree_files"
    while IFS=$'\t' read -r file _rest; do
      [ -n "$file" ] || continue
      fdir=$(dirname "$file")
      printf '%s\n' "${slot_dirs[@]}" | grep -qx -- "$fdir" || { manifest_bad=$((manifest_bad+1)); detail "manifest-slot-unknown $file sits in '$fdir', which the slot table does not name"; }
    done < "$manifest_files"
  fi
fi

# ── one 400 px thumbnail per frame ──────────────────────────────────────────────────────────────────────────
while IFS= read -r file; do
  [ -n "$file" ] || continue
  slot=$(basename "$(dirname "$file")")
  thumb="$root/docs/store/$slot-$(basename "$file" .jpg).png"
  if [ ! -f "$thumb" ]; then
    thumbs_bad=$((thumbs_bad+1)); detail "thumbnail-missing ${thumb#"$root"/}"
    continue
  fi
  thumb_count=$((thumb_count+1))
  tw=$(identify -format '%w' "$thumb[0]" 2>/dev/null)
  if [ "$tw" != "400" ]; then
    thumbs_bad=$((thumbs_bad+1)); detail "thumbnail-width ${thumb#"$root"/} is ${tw}px wide, the README holds 400"
  fi
done < "$tree_files"

# ── the two brand images Play will not publish without ─────────────────────────────────────────────────────
check_brand() { # <path> <w> <h>
  local p="$root/$1" w="$2" h="$3" got
  if [ ! -f "$p" ]; then brand_bad=$((brand_bad+1)); detail "brand-missing $1"; return; fi
  got=$(identify -format '%w %h' "$p[0]" 2>/dev/null)
  if [ "$got" != "$w $h" ]; then brand_bad=$((brand_bad+1)); detail "brand-wrong-size $1 is ${got:-unreadable}, Play holds ${w}x${h}"; fi
}
check_brand store/icon-512.png 512 512
check_brand store/feature-graphic.png 1024 500

# ── the verdict ─────────────────────────────────────────────────────────────────────────────────────────────
refused=$((frames_bad + slots_bad + manifest_bad + thumbs_bad + brand_bad))
if [ "$json" -eq 1 ]; then
  jq -n \
    --argjson frames "$frames_bad" --argjson slots "$slots_bad" --argjson manifest "$manifest_bad" \
    --argjson thumbnails "$thumbs_bad" --argjson brand "$brand_bad" \
    --argjson frameCount "$frame_count" --argjson thumbCount "$thumb_count" \
    --argjson slotCount "${#slot_names[@]}" \
    '{verdict: (if ($frames + $slots + $manifest + $thumbnails + $brand) == 0 then "ok" else "refused" end),
      frames: $frames, slots: $slots, manifest: $manifest, thumbnails: $thumbnails, brand: $brand,
      counted: {slots: $slotCount, frames: $frameCount, thumbnails: $thumbCount}}'
else
  if [ "$refused" -eq 0 ]; then
    printf 'STORE-ASSETS: ok slots=%d frames=%d thumbnails=%d\n' "${#slot_names[@]}" "$frame_count" "$thumb_count"
  else
    printf 'STORE-ASSETS: refused frames=%d slots=%d manifest=%d thumbnails=%d brand=%d\n' \
      "$frames_bad" "$slots_bad" "$manifest_bad" "$thumbs_bad" "$brand_bad"
  fi
fi
[ "$refused" -eq 0 ] || exit 1
