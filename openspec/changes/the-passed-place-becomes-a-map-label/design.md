# Design — the passed place becomes a map label

## Open decisions

none

## Context

- The router publishes a named POI per route node within 30 m of the route
  (`RoutePostprocessor::POIsPostprocessor`, `routingPOI` group, `RoutePostprocessor.cpp:1554`); the step
  collector copies it into `step.poi` on that node's facts-only `RouteStep` (`RouteStepCollector.cpp:379`)
  and sets `step.coord` to the node location (`:254`). `RouteStep.Poi` carries name, database id/object
  reference, object type (node/area/way) and perpendicular distance to the route — no POI coordinate and no
  POI type.
- `passedPlaceFrom` (`core/.../RouteStepGuidance.kt:60`) selects the last named POI of the leg ending at
  the announced manoeuvre. The phone's third instruction line (`NextTurnOverlay.kt:124`) and the car cue
  (`NavigationTemplateMapper.kt:171`) render it beside the distance to the manoeuvre.
- Both surfaces already project geo positions onto the map: the car draws a destination pin + name on the
  Surface Canvas (`AutoMapRendererMarkers.kt:121`, `ProjectionUtils.viewport(...).geoToScreenRotated`) from
  the renderer's volatile viewport state; the phone draws Compose overlays in `ui/mapoverlay/` beside the
  map canvas.
- The car has no host-template overlay layer; its overlays are drawn on its own Surface
  (`NavigationScreen.kt:345` overlay drawer, `SurfaceIndicators`, `SurfaceAttribution`, `CalculationStrip`).

## Decisions

### D1 — The place moves to the map label, not a corrected instruction line

Alternatives:
- **(a) Keep the cue clause and add the distance to the place** (`distance` field exists): fixes the
  wrong number but the place still cannot be located and the text still crowds the manoeuvre cue.
- **(b) Drop the place from the cue and draw it on the map** (chosen).
- **(c) Drop the place entirely**: loses the confirmation the feature was added for.

Chosen (b): the driver gets the place where it is, and the instruction panel states only the manoeuvre and
its distance. The clause is removed from the phone card too for parity (`UI.md` §6: one shared place rule).

### D2 — Selection is the next named route POI ahead

Alternatives:
- **(a) Keep `passedPlaceFrom`'s one-per-leg "last POI before the manoeuvre"**: lingers after passing and
  names a POI the driver may have just passed; cannot hide "on pass" cleanly.
- **(b) Select the next named POI whose along-route offset is ahead of the vehicle** (chosen): the vehicle's
  along-route position is `current.distanceFromStart - current.remainingMeters` (live step carries the
  updated `remainingMeters`); each POI's along-route offset is its carrying step's `distanceFromStart`.
  Passed POIs can never be selected again.
- **(c) All named POIs ahead**: the `routingPOI` group is broad (amenities), so several labels would crowd
  the map.

Chosen (b). The selector lives in `:core` (`RoutePoiLabel.kt` beside `RouteStepGuidance.kt`) and returns an
immutable list-shaped value (`RoutePoiLabel(name, lat, lon, alongRouteOffset)`) with one entry today, so
future kinds add entries without touching the surfaces.

### D3 — Visibility is a 10 s time window, live speed with planned fallback

Alternatives:
- **(a) Distance window**: simple but wrong at speed — 300 m is 40 s at 27 km/h and 6 s at 180 km/h.
- **(b) 10 s window from remaining distance / live GPS speed, falling back to the leg's planned speed**
  (chosen): `speed = state.currentSpeedKmH` when finite and ≥ 5 km/h else `legDistance / legTime` of the
  current step; `etaSeconds = remainingMetersToPoi / speedMps`. Show when `POI ahead && etaSeconds <= 10`.
- **(c) Planned route time only**: stable, but a stop keeps it visible and a fast run shortens the real lead.

Chosen (b); constant `ROUTE_POI_LABEL_LEAD_SECONDS = 10.0` and `MIN_LIVE_SPEED_KMH = 5.0` in `:core`.
Hidden when off route, rerouting or not navigating (state flags already exist).

### D4 — Shared `:core` label value, each surface draws its own overlay

Alternatives:
- **(a) Native libosmscout label**: no complex-label feature in the app's path; would need a submodule patch
  and cannot be styled per surface.
- **(b) Shared `:core` label value + per-surface overlay drawing** (chosen): phone draws a Compose pill
  over the map canvas (same placement/typography as its street-name pill); car draws on the Surface Canvas
  in the overlay drawer, reusing the destination-label projection path (`ProjectionUtils.viewport` +
  `geoToScreenRotated`, renderer `markerViewport/displayedMag/displayedAngle/blitOffset`).
- **(c) Host-template pane**: takes the map away on the car; no such layer for a temporary label.

Chosen (b). The car draw path follows `AutoMapRendererMarkers`'s cached-draw-object pattern (no per-frame
allocations); the overlay drawer already runs on the render thread with `lastState`, so the label is
published as plain volatile fields beside `destMarker*` and read without a native call.

### D5 — Hidden when the visible band excludes the anchor

Alternatives:
- **(a) Hide when the projected anchor lies outside the phone's map area / the car's stable area** (chosen).
- **(b) Clamp to the edge**: an off-screen indicator is a second visual state and a new affordance.
- **(c) Draw regardless**: lands under the host pane or off the surface edge.

Chosen (a): a POI inside the 10 s window is ahead of the vehicle and normally on screen.

### D6 — Future kinds, deferred native gap

The shared model carries a kind field; this change enables only named route POIs. Rest-area / charging
labels need a POI type and a true POI coordinate, neither published today (the carrying node is within
30 m). That native gap (small, upstreamable submodule patch adding the POI type name and coordinate to
`POIAtRouteDescription` / `RouteStep::Poi` / `RouteStep.java`) is filed as a tracker issue and is out of
this change.

## Threading and lifecycle

- Selection/window is pure `:core` code over `NavigationState`; no state kept across calls, no native call.
- Phone: evaluated in composition (`remember(state.steps, state.nextStep, state.currentSpeedKmH, …)`) and
  drawn in the map overlay layer on the UI thread.
- Car: computed when the navigation state is published and written to volatile label fields on
  `AutoMapRenderer` (same pattern as `destMarker*`); the overlay drawer reads them on the render thread.
  No allocation per frame; no `Surface.release()`, no host-thread native call.
- Reroute/off-route/stop clear the label through the existing state transitions; nothing to tear down.

## Verification

- Unit cases named in the spec deltas: `core: RoutePoiLabelTest`,
  `auto: NavigationTemplateMapperTest` "the car cue carries no passing clause",
  `core: CarCompactLabelsTest` "the car compact wording carries no passing clause",
  `app: NextTurnOverlayTest` "the card carries no passing line",
  `auto: RoutePoiLabelTest`, `app: RoutePoiLabelOverlayTest`.
- Visual/on-device measurement: phone and AA emulator screenshots around a POI; the label's pixel position
  against the projected anchor and its disappearance on pass measured with `tools/measure-highlight.py`
  (`pixel-check`); UI-dump geometry for the phone pill bounds; one coordinate-free diagnostics line
  (`ROUTE_POI_LABEL shown=1 hidden=0`-style counts, never coordinates) to log the window state
  (guidelines `Logging.md` §2, §3). If a stationary emulator cannot produce the 10 s approach, the report
  states that and the window is proven by the `:core` case instead.
- Revert-checks: each new invariant (ahead-only selection, 10 s window, hide-on-pass, hide-out-of-band,
  no passing clause in the cue) gets one mutation + the named failing case, restored, then a forced green.

## Risks

- **Collision with the open change `the-car-step-keeps-only-what-its-icon-cannot-say`** which also carries
  deltas for `auto-navigation-hints` and `auto/navigation-view`; that change must archive or drop its delta
  first, or this change rebases onto its text.
- **Node coordinate vs true POI position**: the label is anchored at the route node (≤30 m off); acceptable
  for a name pill, and recorded in the tracker issue as part of the future-kind gap.
- **Auto-zoom framing**: at high speed the 10 s lead may place the POI outside the band → label hidden;
  acceptable per D5, observable on device.
