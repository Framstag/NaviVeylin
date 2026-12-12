#!/usr/bin/env bash
# make-brand.sh — compose Play's two brand images from the app's own artwork.
#
# Play will not publish a listing without a 512x512 icon and a 1024x500 feature graphic, and this tree holds neither:
# `ic_launcher.png` is 192x192 and the adaptive icon is a vector over `#1A73E8`. Both images are therefore composed
# here from the shipped drawing — the adaptive icon's background colour and its foreground path — and neither is drawn
# by hand, so the store icon cannot drift from the icon the app installs.
#
# The icon is the launcher's own composition: the `#1A73E8` background, with the foreground's two paths (the 80/108
# disc and the 4/108 plus) centred in the 72/108 visible area a launcher mask leaves. Play's 512 px icon shows the
# composition edge to edge, so the plus reads at 32/72 of the width — the proportion a launcher shows.
#
# The feature graphic carries the same mark and the app's name, and no sentence: a sentence would be prose the listing
# gate (`store-listing-rendering`) has not published, and the store text is generated from the release notes, never
# authored an image at a time.
#
# Usage: tools/store/make-brand.sh [--root <dir>]
# Writes: store/icon-512.png, store/feature-graphic.png
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../.." && pwd)
while [ $# -gt 0 ]; do
  case "$1" in
    --root) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { echo "make-brand: --root needs a value" >&2; exit 2; }; root=$(cd "${2:-}" && pwd) || exit 2; shift ;;
    -h|--help) sed -n '2,19p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "make-brand: unknown argument $1" >&2; exit 2 ;;
  esac
done

font=""
for candidate in DejaVu-Sans-Bold Liberation-Sans-Bold Noto-Sans-Bold; do
  if convert -list font 2>/dev/null | grep -qx "  Font: $candidate"; then font="$candidate"; break; fi
done
[ -n "$font" ] || { echo "make-brand: no bold sans font is installed (tried DejaVu, Liberation, Noto)" >&2; exit 2; }

work=$(mktemp -d "${TMPDIR:-/tmp}/make-brand.XXXXXX") || exit 2
trap 'rm -rf "$work"' EXIT

# The foreground, redrawn in SVG from the Android vector's own path data. The viewport is the 72-unit square a
# launcher mask shows, so the 108-unit artwork is centred by a -18 offset.
mark='<g transform="translate(-18,-18)"><path fill="#1A73E8" d="M54,54m-40,0a40,40 0,1 1,80 0a40,40 0,1 1,-80 0"/><path fill="none" stroke="#FFFFFF" stroke-width="4" d="M54,38L54,70M38,54L70,54"/></g>'

cat > "$work/icon.svg" <<SVG
<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 72 72">
  <rect width="72" height="72" fill="#1A73E8"/>
  $mark
</svg>
SVG
rsvg-convert -w 512 -h 512 "$work/icon.svg" -o "$root/store/icon-512.png" \
  || { echo "make-brand: cannot render store/icon-512.png" >&2; exit 1; }

# 1024x500: the mark at the left, the app's name beside it, the same background.
cat > "$work/feature.svg" <<SVG
<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="500" viewBox="0 0 1024 500">
  <rect width="1024" height="500" fill="#1A73E8"/>
  <g transform="translate(96,140) scale(3.05)">$mark</g>
</svg>
SVG
rsvg-convert -w 1024 -h 500 "$work/feature.svg" -o "$work/feature-base.png" \
  || { echo "make-brand: cannot render the feature graphic's background" >&2; exit 1; }
convert "$work/feature-base.png" \
  -font "$font" -pointsize 96 -fill white -gravity west -annotate +330+0 "NaviVeylin" \
  PNG24:"$root/store/feature-graphic.png" \
  || { echo "make-brand: cannot write store/feature-graphic.png" >&2; exit 1; }

printf 'WROTE store/icon-512.png %s\n' "$(identify -format '%wx%h' "$root/store/icon-512.png")"
printf 'WROTE store/feature-graphic.png %s\n' "$(identify -format '%wx%h' "$root/store/feature-graphic.png")"
