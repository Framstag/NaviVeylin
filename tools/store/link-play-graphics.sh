#!/usr/bin/env bash
# link-play-graphics.sh — materialise the GPP listing `graphics/` trees as symlinks into `store/`.
#
# The committed screenshots and brand images live under `store/` (checked by `tools/check-store-assets.sh`).
# Gradle Play Publisher reads them from `app/src/main/play/listings/<lang>/graphics/<type>/`, one directory per
# Play image type, and it does not inherit graphics across languages — so every listing language gets its own
# links, and no second copy of the bytes is committed.
#
# Mapping (GPP directory → `store/` source):
#   icon/                     store/icon-512.png
#   feature-graphic/          store/feature-graphic.png
#   phone-screenshots/        store/phone/*.jpg
#   tablet-screenshots/       store/tablet-7/*.jpg
#   large-tablet-screenshots/ store/tablet-10/*.jpg
#
# The AAOS slots (`store/aaos-portrait`, `store/aaos-landscape`) are the automotive listing's frames and are not
# attached to the shared mobile listing here.
#
# Usage: link-play-graphics.sh [<root>]
set -euo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "${1:-"$script_dir/../.."}" && pwd)
play="$root/app/src/main/play/listings"
[ -d "$play" ] || { printf 'link-play-graphics: no listing tree at %s\n' "${play#"$root"/}" >&2; exit 2; }

link() { # <play file> <store relative file>
  local dest="$1" src="$2" dir rel
  dir=$(dirname "$dest")
  mkdir -p "$dir"
  rel=$(realpath --relative-to="$dir" "$root/$src")
  ln -sfn "$rel" "$dest"
}

for lang_dir in "$play"/*/; do
  lang=$(basename "$lang_dir")
  g="$lang_dir/graphics"
  link "$g/icon/icon.png" store/icon-512.png
  link "$g/feature-graphic/feature-graphic.png" store/feature-graphic.png
  for f in "$root"/store/phone/*.jpg; do link "$g/phone-screenshots/$(basename "$f")" "store/phone/$(basename "$f")"; done
  for f in "$root"/store/tablet-7/*.jpg; do link "$g/tablet-screenshots/$(basename "$f")" "store/tablet-7/$(basename "$f")"; done
  for f in "$root"/store/tablet-10/*.jpg; do link "$g/large-tablet-screenshots/$(basename "$f")" "store/tablet-10/$(basename "$f")"; done
done
