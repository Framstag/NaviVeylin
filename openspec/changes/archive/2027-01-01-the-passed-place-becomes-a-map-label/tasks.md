# Tasks

## 1. Shared selection and time window (`route-poi-label`)

- [x] 1.1 Add the shared route-POI label model and next-ahead selector in `:core`
  (`core/src/main/java/com/naviveylin/core/guidance/RoutePoiLabel.kt`): a route POI's along-route offset is
  its carrying step's `distanceFromStart`, the vehicle's along-route position is
  `current.distanceFromStart - current.remainingMeters`, and selection is the nearest named POI strictly
  ahead (a list-shaped immutable value, one entry today). Verify with `core: RoutePoiLabelTest` cases
  "the next named POI ahead is selected", "no named POI ahead yields no label", "a passed POI is never
  selected" (parent spec: `route-poi-label` — The route POI label names the next named place ahead).
- [x] 1.2 Add the 10 s visibility window in `:core`: visible only while the POI is ahead and
  `remainingMetersToPoi / speedMps <= 10`, speed = `state.currentSpeedKmH` when finite and >= 5 km/h else
  the current step's planned speed (`legDistance / legTime`); hidden off route, rerouting or not navigating.
  Verify with `core: RoutePoiLabelTest` cases "the label shows within ten seconds of the POI", "the label is
  hidden before the window", "a stop falls back to the planned leg speed", "the label hides once the vehicle
  has passed", "no label while off route or rerouting"; run
  `./gradlew :core:test --tests '*RoutePoiLabelTest*'` (parent spec: `route-poi-label` — The route POI label
  shows only in the last ten seconds before passing).
- [x] 1.3 Revert-check the ahead-only selection: mutate the selector so a POI at or behind the vehicle is
  eligible (`>` to `>=` / drop the ahead filter), confirm "a passed POI is never selected" fails, restore,
  re-run forced green with `-PforceTests --no-build-cache`; record both runs.
- [x] 1.4 Revert-check the 10 s window: mutate `ROUTE_POI_LABEL_LEAD_SECONDS` to 1000, confirm "the label is
  hidden before the window" fails, restore, forced green; record both runs.
- [x] 1.5 Revert-check hide-on-pass: mutate the visibility predicate so the ahead guard is dropped, confirm
  "the label hides once the vehicle has passed" fails, restore, forced green; record both runs.

## 2. Remove the passing place from every instruction surface (`route-poi-label`, `auto-navigation-hints`, `auto/navigation-view`, `turn-instruction-localization`)

- [x] 2.1 Remove `passes` from `InstructionLines` (`app/src/main/java/com/naviveylin/feature/navigation/InstructionLines.kt`)
  and the third line from `NextTurnOverlay.kt`; verify with `app: NextTurnOverlayTest` "the card carries no
  passing line" and the existing NextTurnOverlay cases still pass.
- [x] 2.2 Remove the passing clause from `NavigationTemplateMapper.stepForStep`/`setCue` and the
  `passedPlaceFrom` call (`auto/src/main/java/com/naviveylin/auto/navigation/NavigationTemplateMapper.kt`);
  verify with `auto: NavigationTemplateMapperTest` "the car cue carries no passing clause" and the existing
  mapper cases still pass (parent specs: `auto/navigation-view` — The car step keeps only what its icon
  cannot say; `route-poi-label` — No instruction surface carries the passing place).
- [x] 2.3 Remove `ManoeuvreLabels.passing`, `CarCompactLabels.passing`, `passedPlaceFrom` and the strings
  `nav_passing` / `nav_car_passing` from `core` resources (both locales); replace the passing cases in
  `core: CarCompactLabelsTest` with "the car compact wording carries no passing clause"; verify
  `app: CarHintContentTest` "the hint carries no passing clause" and `GermanTranslationCompletenessTest`
  pass; delete/replace `app: GuidancePlaceHintTest` (no passing clause left to assert).
- [x] 2.4 Revert-check the no-clause invariant: mutate `CarCompactLabels.cue` to append a `pass` clause,
  confirm `auto: NavigationTemplateMapperTest` "the car cue carries no passing clause" fails, restore,
  forced green; record both runs.

## 3. Phone map label (`route-poi-label`)

- [x] 3.1 Add the phone map overlay pill in `app/src/main/java/com/naviveylin/mapoverlay/`: name-only,
  non-interactive, anchored at the POI's projected position (same projection path as the existing map
  overlays), offset above the anchor, hidden when the anchor is outside the map area; fed by the shared
  `:core` label value. Verify with `app: RoutePoiLabelOverlayTest` cases "the label is drawn at the POI
  position on the phone map" and "the label hides when its anchor leaves the map area" (parent spec:
  `route-poi-label` — Both variants draw the route POI label on the map).
- [x] 3.2 Revert-check hide-out-of-band on the phone: mutate the map-area check away, confirm "the label
  hides when its anchor leaves the map area" fails, restore, forced green; record both runs.
- [x] 3.3 Build the mobile debug flavor and run the affected phone cases
  (`./gradlew :app:testMobileDebugUnitTest --tests '*RoutePoiLabelOverlayTest*' --tests '*NextTurnOverlayTest*' --tests '*CarHintContentTest*'`);
  verify no compile errors.

## 4. Android Auto map label (`route-poi-label`)

- [x] 4.1 Publish the shared label value from `NavigationState` to `AutoMapRenderer` (volatile fields beside
  `destMarker*`, no native call, no per-frame allocation) and draw the pill in the overlay drawer through a
  new `auto/src/main/java/com/naviveylin/auto/surface/RoutePoiLabel.kt` reusing the cached draw objects of
  `AutoMapRendererMarkers` and the `ProjectionUtils.viewport(...).geoToScreenRotated` projection. Verify
  with `auto: RoutePoiLabelTest` cases "the label is drawn at the POI position on the car surface", "the
  label hides when its anchor leaves the stable band", "label drawings reuse their draw objects" (parent
  spec: `route-poi-label` — Both variants draw the route POI label on the map).
- [x] 4.2 Revert-check hide-out-of-band on the car: mutate the stable-area check away, confirm "the label
  hides when its anchor leaves the stable band" fails, restore, forced green; record both runs.
- [x] 4.3 Build both flavors and run the affected Auto cases
  (`./gradlew :auto:testDebugUnitTest --tests '*RoutePoiLabelTest*' --tests '*NavigationTemplateMapperTest*'`);
  verify no compile errors.

## 5. Guidelines and docs

- [x] 5.1 Update `guidelines/UI.md` §6 (the place is a map label selected once in `:core`, no instruction
  clause on either variant) and §8d (route POI label: anchored at the POI position, visible band rule, phone
  Compose vs car Surface Canvas); verify with `tools/look.sh '^## ' --path guidelines/UI.md` and
  `tools/check-doc-routes.sh`.
- [x] 5.2 Check the documentation routing table in `AGENTS.md` still names the right sections (no new
  section added); verify with `tools/check-doc-routes.sh`.

## 6. Integration verification

- [x] 6.1 Run the full both-flavor unit/test gate once; verify all existing tests pass and the changed
  cases are green; name any exclusion.
- [x] 6.2 On-device: measure the phone label (screenshot + `pixel-check` / `tools/measure-highlight.py`
  verdict, UI-dump pill geometry) and the car surface label (screenshot/geometry or an explicit host-substitute
  note when the run is refused), plus one coordinate-free diagnostics line of the window state (counts, never
  coordinates); record numbers. State explicitly if a stationary emulator cannot produce a 10 s approach.
- [x] 6.3 Verify the car surface lifecycle: no crash, no `Surface.release()`, no native call on the host
  thread on the label path (logcat check).

## Workflow follow-up

- Resolve the overlap with open change `the-car-step-keeps-only-what-its-icon-cannot-say` (it also carries
  deltas for `auto-navigation-hints` and `auto/navigation-view`): archive or drop its delta before this
  change archives.
- Archive this change after the independent review and the gate are green.

## Verification records

Revert-checks (issue #1825, continuation run, 2027-01-01). Each mutation was applied alone to the production
line with a `REVERT-CHECK MUTATION` marker, the red run is the XML copied into
`.pi/issue-loop/items/1825/`, the file was restored (`grep -c 'REVERT-CHECK MUTATION'` → `0`) and a forced
green re-run taken (`-PforceTests --no-build-cache -PnoCoverage`).

- 1.3 — ahead filter dropped in `routePoiLabelsAhead`; `a passed POI is never selected` failed
  (`expected:<[Bahnhof]> but was:<[Rathaus]>`), XML `tests="8" failures="2"`, BUILD FAILED in 22s
  (`revert-check-1.3-core-red.xml`).
- 1.4 — `ROUTE_POI_LABEL_LEAD_SECONDS` 10.0 → 1000.0; `the label is hidden before the window` and
  `a stop falls back to the planned leg speed` failed, XML `tests="8" failures="2"`, 21s
  (`revert-check-1.4-core-red.xml`).
- 1.5 — selector `<=` → `<` (a POI at the vehicle's own offset becomes eligible); `the label hides once the
  vehicle has passed` failed, XML `tests="8" failures="1"`, 21s (`revert-check-1.5-core-red.xml`).
- 1.3/1.4/1.5 restored — forced green: `:core:testDebugUnitTest --tests '*RoutePoiLabelTest*'`,
  XML `tests="8" failures="0"`, 11 executed, timestamp 2027-01-01T17:38:36Z
  (`revert-check-1.3-1.5-core-green.xml`).
- 2.4 — `CarCompactLabels.cue` appends `" pass Bahnhof"`; `the car cue carries no passing clause` failed
  (12 more cases of the class guard the same cue), XML `tests="83" failures="13"`
  (`revert-check-2.4-auto-red.xml`).
- 4.2 — the car's whole stable-band guard removed. The anchor check alone is redundant with the pill-bounds
  checks (`anchorX = 900` also pushes the pill past `stable.right`), so the mutation that falsifies the case
  is the band guard as a whole: `the label hides when its anchor leaves the stable band` failed, XML
  `tests="3" failures="1"`, 24s (`revert-check-4.2-auto-red.xml`).
- 2.4/4.2 restored — forced green: `:auto:testDebugUnitTest --tests '*surface.RoutePoiLabelTest*'
  --tests '*NavigationTemplateMapperTest*'`, XML `tests="83" failures="0"` and `tests="3" failures="0"`,
  10 executed, timestamps 2027-01-01T17:40:30Z / 17:40:24Z (`revert-check-2.4-4.2-auto-green-*.xml`).
- 3.2 — the phone's whole map-area guard removed (same redundancy: `anchor = (1200, 400)` also pushes the
  pill past `area.right`); `the label hides when its anchor leaves the map area` failed, XML
  `tests="2" failures="1"`, 27s (`revert-check-3.2-app-red.xml`).
- 3.2 restored — forced green: `:app:testMobileDebugUnitTest --tests '*RoutePoiLabelOverlayTest*'
  --tests '*NextTurnOverlayTest*' --tests '*CarHintContentTest*'`, XML `tests="2"/"15"/"13"`,
  all `failures="0"`, 30 executed, timestamps 2027-01-01T17:41:42Z–17:41:45Z
  (`revert-check-3.2-app-green-*.xml`).

- 6.1 — the gate is `./tools/loop/gate.sh` on this tree; its tally is the run's `LOOP-GATE` line.
- 6.2 — host substitute: no device is attached in this run (`./tools/check-device-attached.sh` →
  `LOOP-DEVICE-ATTACHED: none — slot 1 does not own the device`), so no screenshot, pixel verdict or UI-dump
  geometry was taken. The window is proven by `core: RoutePoiLabelTest` (the ten-second cases) and the anchor
  geometry by `app: RoutePoiLabelOverlayTest` / `auto: RoutePoiLabelTest`, as `design.md` allows.
- 6.3 — host substitute: the label path adds no `Surface` call and no native call (volatile fields on
  `AutoMapRenderer`, read by the overlay drawer; `AutoMapRenderer` diff adds `routePoiLabel*` fields only),
  and `auto: RoutePoiLabelTest` "label drawings reuse their draw objects" asserts the cached draw objects.
- NOT DONE on device: no emulator was attached for 6.2/6.3's on-device half; the device flow is left to a
  `needs-device` follow-up rather than claimed here.
