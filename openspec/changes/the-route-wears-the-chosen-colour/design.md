# Design — the route wears the chosen colour

## Decision: the colour arrives as a ColorFeature on the route way

`MapPainter::CalculateLineColor` already honours `preferColorFeature` and `ColorFeature` is
registered in `TypeConfig`. The fill rule `[TYPE _route] WAY` therefore adds
`preferColorFeature: true` and the bridge sets the value on the route way's feature buffer from the
new `int routeColor` parameter (ARGB; `0` = none, keep the stylesheet's `@routeColor`). One frame per
change, no stylesheet reload, no constant re-evaluation.

Alternatives rejected:

- **Reload a stylesheet with a substituted constant** — a reload per colour pick and a parse-time
  value; not one frame, and the stylesheet is shared by both surfaces.
- **Draw the route in Kotlin over the bitmap** — misses the native casing stroke, label order and
  every zoom, and duplicates the renderer's geometry.

## Decision: the casing stays the stylesheet's constant, the fill is the one colour feature

One `ColorFeature` per way; the rim stays `@routeCasingColor` (`#6a1b9a` daylight, `#ffffff` dark),
which clears `EDGE_MIN` 1.25 against every admissible centre (daylight worst 2.02:1, dark worst
7.2:1). A rim that follows the pick would need the route pushed as two ways; deferred.

## Decision: the shipped night fill becomes opaque `#7b1fa2`

The previous `#ff000088` over the opaque white casing composites to `(255, 119, 119)` and measures
1.60:1 against the night way label `#cccccc`. An opaque dark fill is the only shape that can clear
4.5:1 over the white casing (a translucent fill lifts the centre toward white); `#7b1fa2` measures
5.11:1 against the label and 8.20:1 against the casing, with 40.6 degrees of hue distance from the
nearest night road class.

## Decision: the guard lives in `com.naviveylin.core.palette` (concept)

Pure colour arithmetic and one guard with the three predicates the shipped defaults are held to:

- `TEXT_CONTRAST >= 4.5`: the composited centre (fill over the presentation's casing) against the
  presentation's way label (`#000000` daylight, `#cccccc` dark);
- `EDGE_CONTRAST >= 1.25`: the composited centre against the casing;
- `HUE_DISTANCE >= 25 deg`: shortest angular distance from every road-class colour of the
  presentation.

The reference constants are the shipped standard stylesheet's (`standard.oss`, `route.oss`), the same
values `DaylightPaletteContrastTest` pins. Both presentations share the preset list; an option that
fails in the row's presentation is refused with its measured value and threshold, and the stored
colour is left unchanged.

Alternatives rejected: a guard inside `ui.settings` (not reusable by the car or tests and not a
concept); parsing the packaged stylesheet at runtime (the app cannot parse `.oss` and the constants
are contract-pinned by tests).

## Decision: settings store the hex, null means stylesheet default

`AppSettings.routeColourDay` / `routeColourNight` are nullable strings (`#rrggbb` or `#rrggbbaa`),
mirrored through `AutoSettings` so both surfaces read the same value. The renderer receives the
parsed ARGB word or `0` when unset. The phone pushes the resolved presentation's value whenever the
presentation or the settings document changes; the car's renderer stores both and picks by its
applied `darkPresentation`. Threading: all pushes are value-typed volatile fields read once per
render job; no native call on the host thread.

## Verification

- Unit: `RouteColourGuardTest` (defaults, presets, refusals with measured values, hex parsing),
  `DaylightPaletteContrastTest` (new night-branch cases), `MapRenderUtilTest` (route colour reaches
  the overlay entry point; sentinel `0` otherwise), `AutoSettingsMappingTest` (round trip),
  `SettingsSurfaceColourTest` (picker measurements, refusal leaves the stored value unchanged, an
  admissible pick is stored and shown). Submodule `RouteStyleColorsTest` pins the new night pair and
  `preferColorFeature` on the fill only.
- Native: all three ABIs compile (`:app:buildCMakeDebug[arm64-v8a|armeabi-v7a|x86_64]`).
- On-device (owed): `pixel-check` verdict on a chosen colour in both presentations, and the night
  default read from a screenshot.
