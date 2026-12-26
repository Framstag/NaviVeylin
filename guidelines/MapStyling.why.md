# MapStyling — the rationale

This is the rationale layer of `guidelines/MapStyling.md`: the failed-load history and the packaging
failures behind the stylesheet and icon rules. An anchor here names a section number the base document
carries.

## §15a Stylesheet load failure (app side) — why a rejected style is never rendered

A stylesheet that fails to load once is not retried on every frame; the app refuses the style and
keeps the previous one, because a render against a half-loaded stylesheet crashed the app in the
rounds that produced this rule. The rule is stated in `guidelines/MapStyling.md` §15a.

## §16a POI icons — the packaging failures behind the fallback

Icons that the configured directory does not carry fall back to a symbol; the packaging failures that
produced the fallback are the reason the rule exists. The rule is stated in `guidelines/MapStyling.md`
§16a.

## §20 Label wrapping — the pango measurement

- `pkg-config --modversion pangocairo` answers `1.58.0` when pointed at one of the three Android
  vcpkg triplets that install pango, harfbuzz and fribidi (measured 2026-10-26); the module's own
  detection is what does not reach them.

## §8a The daylight palette's contrast derivations

Way labels are drawn after way fills and carry no halo, so every road fill is a black label's backdrop.
The former motorway `#4440ec` gave only 3.19:1; the new fills give 5.97 / 8.97 / 8.95 / 14.57. Highway
shields draw WHITE text, so their own darker constant `darken(base, 0.45)` (`#454387` / `#5a5987` /
`#874c4c`) gives white text 8.73 / 6.53 / 6.63; reusing the road fill would leave shield text at
3.52 / 2.34 / 2.35, and the trunk and primary shields were already failing at 3.83 / 3.90. The
`thinXColor` hairline (the `<0.45mm:3px` branch, which the renderer enters only below 0.45 mm *and* 3 px) is
judged on 1.6:1 plus a 25-degree hue separation from land, not on the text threshold — the palette already
ships `thinSecondaryColor` at 1.22:1 and `thinTertiaryColor` at 1.08:1, and a luminance-only floor of 2.0 is
unsatisfiable for the new trunk and primary fills, which are themselves only 2.02:1 and 2.03:1 against land.
`motorwayJunctionLabelColor` relies on `style: emphasize` (the Cairo painter strokes a white glyph halo),
which is part of the requirement, not an optional extra.
