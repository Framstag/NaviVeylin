# The passed place becomes a map label

LOOP-ROUTE: guidelines/UI.md §6

## Why

The passing place a route POI names is presented as text inside the turn instruction, beside the distance to
the manoeuvre: the car cue reads `Hauptstraße pass Bahnhof` (`NavigationTemplateMapper.kt:171`) and the phone
card shows the place as a third line (`NextTurnOverlay.kt:124`), both next to `remainingMeters`, which is the
distance to the **turn**, not to the place. The label therefore claims a distance the place does not have, and
nothing on the map shows where the place actually is — the driver cannot locate it.

## What Changes

- **REMOVE the passing place from every instruction text** on both variants: the car's compact cue (current
  step) and the phone's third instruction line stop naming the place; `ManoeuvreLabels.passing`,
  `CarCompactLabels.passing` and the two `:core` string keys (`nav_passing`, `nav_car_passing`) become dead
  and are deleted.
- **ADD a temporary route-POI map label on both variants**: the next named route POI ahead of the vehicle is
  drawn as a name-only, non-interactive pill anchored at the POI's published node position on the map surface
  (phone Compose overlay, Android Auto Surface Canvas overlay).
- **Visibility window**: the label appears when the estimated time to the POI is at most 10 s (remaining
  distance / live GPS speed, falling back to the leg's planned speed `legDistance/legTime` when the GPS speed
  is unknown or below 5 km/h) and hides as soon as the vehicle has passed the POI; a passed POI never
  re-shows. Hidden while off route, rerouting or not navigating. Hidden when the projected anchor falls
  outside the visible/stable map band.
- **General mechanism**: selection is a shared `:core` value (a list shape, not one string on the manoeuvre)
  so later label kinds (rest area, charging station, …) can be added without reworking the surfaces. This
  change enables only named route POIs from the stylesheet's `routingPOI` group.
- **No native change in this change.** The published `RouteStep.Poi` carries name, object identity and
  perpendicular distance only — no type and no true POI coordinate; the carrying step's node coordinate
  (within 30 m of the POI) is enough for a name pill. The missing type/coordinate for future kinds is filed
  as a tracker issue.

## Capabilities

- **New Capabilities**
  - `route-poi-label` — the shared "next named route POI ahead" selection, its 10 s time window and the
    visible/hidden rules, and the per-surface map label presentation (name only, anchored at the POI's
    position, hidden out of the map band).
- **Modified Capabilities**
  - `auto-navigation-hints` — remove the requirement "An instruction names what the manoeuvre passes"
    (superseded by `route-poi-label`).
  - `auto/navigation-view` — "The car step keeps only what its icon cannot say" no longer carries a passing
    clause.
  - `turn-instruction-localization` — the car compact resource set and the shared resource keys no longer
    carry the passing clause (`nav_car_passing`, `nav_passing`).

## Impact

- `:core` (`core/src/main/java/com/naviveylin/core/guidance/`): new route-POI-ahead selection + label model
  + window constant; remove `ManoeuvreLabels.passing` and `CarCompactLabels.passing`; delete `nav_passing`
  and `nav_car_passing` from `values/strings.xml` and `values-de/strings.xml`.
- `:app` (phone): `ui/navigation/NextTurnOverlay.kt` (drop the third line),
  `feature/navigation/InstructionLines.kt` (drop `passes`), new map overlay drawn at the projected POI
  position (`mapoverlay/` alongside the existing overlays), `res/` strings if any.
- `:auto`: `auto/navigation/NavigationTemplateMapper.kt` (`setCue` without passing clause),
  `auto/navigation/NavigationScreen.kt` overlay drawer, new `auto/surface/` Canvas label drawing in the
  style of `StreetNameLabel.kt` / the destination pin label in `auto/render/AutoMapRendererMarkers.kt`.
- Tests: replace `app: GuidancePlaceHintTest` (and the car/phone cue cases that assert the passing clause);
  new `:core` selector/window cases, phone label case, AA label draw case; on-device measurement of the label
  position and its hide-on-pass.
- Guidelines: `guidelines/UI.md` §6 (shared place rule) and §8d (map presentation / no overlay layer wording)
  updated in this change.
- **Dependency / collision**: open change `the-car-step-keeps-only-what-its-icon-cannot-say` (no tasks yet)
  carries a MODIFIED block of `auto-navigation-hints`'s "An instruction names what the manoeuvre passes" and
  of `auto/navigation-view`; it must archive or drop that delta before this change archives.
- Additive at the data model level; the visible change is a removal of instruction text plus a new map
  overlay. Rollback: revert the change's commit set (the removed strings/functions and the label drawing are
  the whole delta; no persisted data or schema).

surface: 1 new :core label module, 4 phone files, 4 Auto files, 2 removed string keys, 5 requirements and
13 scenarios added to 1 new spec, 3 delta files — counted with
`grep -hc '^#### Scenario:' openspec/changes/the-passed-place-becomes-a-map-label/specs/route-poi-label/spec.md`.
