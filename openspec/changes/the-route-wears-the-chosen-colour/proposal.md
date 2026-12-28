# The route wears the chosen colour

## Why

The active route's fill is fixed by the stylesheet (`stylesheets/include/route.oss`): one violet in
daylight, one translucent red in the dark. A user who cannot tell the violet route from the roads
under it has no recourse, and there is no night colour to choose at all. The shipped night pair is
also unreadable under the night way label: `#ff000088` over its white casing composites to
`(255, 119, 119)` and gives the `#cccccc` label 1.60:1 where the project's text threshold is 4.5:1
(issue #1353).

## What Changes

- The `_route` WAY **fill** rule declares `preferColorFeature: true`; the route way carries the
  chosen colour as a `ColorFeature` value and the painter takes it without a stylesheet reload or a
  constant re-evaluation. The `WAY#outline` casing rule is unchanged — the rim stays the
  stylesheet's constant.
- The shipped dark fill becomes opaque `#7b1fa2` over the white casing: 5.11:1 against the night way
  label and 8.20:1 against the casing.
- The render bridge gains one `int routeColor` parameter on `renderWithRouteAndPois` and
  `renderInto` (ARGB; the sentinel `0` keeps the stylesheet colour), and the bridge sets the route
  way's `ColorFeature` when it is non-zero. The submodule patch is minimal and upstreamable, on
  `naviveylin-local`, with the gitlink bump in the same landing.
- A new `core.palette` concept package holds the colour arithmetic and the guard: a chosen colour is
  admitted only if its composited centre clears the way-label contrast (4.5:1), the casing contrast
  (1.25:1) and the hue distance from every road class (25 degrees) for the presentation it will be
  drawn in.
- The settings gain a persisted daylight and dark route colour (hex, `null` = stylesheet default),
  edited in the "Karte" topic by a `COLOR` picker that shows each option's measured text/edge/hue
  values and refuses an unreadable pick with the measurement it missed, leaving the stored colour
  unchanged. Both surfaces read the same values; the car picks day or night from its applied
  presentation.

## Impact

- Affected modules: `:core` (new `com.naviveylin.core.palette` package, `MapRenderUtil`,
  `AutoSettings`), `:app` (`MapRenderer`, `MapRendererRenderPath`, map-state settings wiring,
  `SettingsStorage`, the settings rows/surface), `:auto` (`AutoMapRenderer`, `RendererGate`, the
  three map screens' settings load), `:osmscout-client-java` (native declaration),
  `app/src/main/cpp/libosmscout` (submodule: `route.oss`, `OSMScoutClient.cpp`, the submodule Java
  declarations, `RouteStyleColorsTest`).
- Affected specs: `route-appearance` (modified dark-presentation requirements; one added requirement
  for the user-chosen colour).
- Affected guidelines: none (no guideline states the old night pair).
- Additive and backward compatible: an older settings file decodes to `null` (stylesheet default);
  callers of the render entry points pass `0` and keep today's paint. Rollback: revert the gitlink
  bump and the main-repo commit; the submodule commit stays on `naviveylin-local`.
