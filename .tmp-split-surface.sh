#!/usr/bin/env bash
# THROWAWAY (change package-structure-completion, group 5): split `auto.render`'s surface kit out.
#
# The row held 23 production files after 5.2 — over the extent ceiling — so the drawing kit leaves it for
# `auto.surface`: the renderer's loop, gate, viewport and controller stay in `auto.render` (14), the
# surface's layout, indicators, attribution, style appliers, glyphs and street-name updaters leave (9).
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

SRC=auto/src/main/java/com/naviveylin/auto
TEST=auto/src/test/java/com/naviveylin/auto
mkdir -p "$SRC/surface" "$TEST/surface"

for f in SurfaceLayout SurfaceIndicators SurfaceAttribution CarStyleApplier CarStyleLoadNotifier \
         CarGlyphs ManeuverGlyphs StreetNameLabel StreetNameUpdater; do
  git mv "$SRC/render/$f.kt" "$SRC/surface/$f.kt" || { echo "main move failed: $f" >&2; exit 1; }
  sed -i 's/^package com\.naviveylin\.auto\.render$/package com.naviveylin.auto.surface/' "$SRC/surface/$f.kt"
done

# The test cases named after a moved file follow it.
for f in SurfaceLayoutTest SurfaceIndicatorsTest SurfaceAttributionTest StreetNameLabelTest StreetNameUpdaterTest; do
  [ -f "$TEST/render/$f.kt" ] || { echo "no test $f" >&2; continue; }
  git mv "$TEST/render/$f.kt" "$TEST/surface/$f.kt"
  sed -i 's/^package com\.naviveylin\.auto\.render$/package com.naviveylin.auto.surface/' "$TEST/surface/$f.kt"
done

echo "render: $(ls "$SRC/render" | wc -l) main, $(ls "$TEST/render" | wc -l) test"
echo "surface: $(ls "$SRC/surface" | wc -l) main, $(ls "$TEST/surface" | wc -l) test"
