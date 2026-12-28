# Tasks — the route wears the chosen colour

## 1. Submodule paint and bridge (spec: `route-appearance`)

- [x] 1.1 Patch `stylesheets/include/route.oss`: `preferColorFeature: true` on the `[TYPE _route] WAY` fill rule only; dark fill becomes `#7b1fa2` over the white casing. Verified by submodule `RouteStyleColorsTest` (fill prefers the feature, casing does not; night pair pinned).
- [x] 1.2 Patch `libosmscout-client-java/src/OSMScoutClient.cpp`: `renderMapIntoPixels` takes `jint routeColor` and sets the route way's `ColorFeature` when non-zero; `renderWithRouteAndPois` and `renderInto` gain the parameter; `render` passes `0`. Verified by `:app:buildCMakeDebug[arm64-v8a]`.
- [x] 1.3 Commit the submodule patch on `naviveylin-local`, push, and bump the gitlink in the main-repo commit.
- [x] 1.4 Update `RouteStyleColorsTest.cpp` for the night pair and the fill-only preference.

## 2. Bridge declaration and call sites (spec: `route-appearance`)

- [x] 2.1 Add `int routeColor` to the `:osmscout-client-java` override declarations (`renderWithRouteAndPois`, `renderInto`) with javadoc; update `OSMScoutClientConveniences.renderWithRoute` to pass `0`.
- [x] 2.2 Thread `routeColour: Int = 0` through `MapRenderUtil.renderToBitmap` / `renderInto` / `renderPixels` into both native entry points; record it in the render job and tile path of `MapRenderer`.
- [x] 2.3 Sweep the test doubles (`FakeClientRenderBase`, `FakeAutoRenderClient`, `FakeMapScreenClient`, `FakeOSMScoutClient.java`) and direct calls; verified by `:core:compileDebugUnitTestKotlin`, `:app:compileMobileDebugUnitTestKotlin`, `:auto:compileDebugUnitTestKotlin`.
- [x] 2.4 `MapRenderUtilTest` asserts the chosen colour reaches the overlay entry point and an unset colour passes `0`.

## 3. Guard and settings (spec: `route-appearance`)

- [x] 3.1 Add `com.naviveylin.core.palette` (`RouteColour`, `RouteColourGuard`, verdict/predicate/measurement) and its `architecture/structure.tsv` row; `RouteColourGuardTest` covers both shipped defaults, the presets per presentation, refused colours with measured/required values, and hex parsing.
- [x] 3.2 Add `AppSettings.routeColourDay` / `routeColourNight` (nullable hex) and the `AutoSettings` mirror; `AutoSettingsMappingTest` round-trips both directions and keeps `null`.
- [x] 3.3 Add the two "Karte" rows (`route-colour-day`, `route-colour-night`) with the `COLOR` control payload; update `MapTopicTest` and `SettingsRegistryTest` classifications.
- [x] 3.4 Render the `COLOR` picker sheet in `SettingsSurface.kt` with measured values per option and the refusal message (en + de strings); `SettingsSurfaceColourTest` covers measurements, both refusal kinds (hue daylight, text dark) leaving the stored value unchanged, and an admissible pick stored and shown.
- [x] 3.5 Push the resolved presentation's colour from the phone map state (`pushDaylight`, settings document, persisted settings) and from the three car screens through `RendererGate` to `AutoMapRenderer`, which picks day/night by its applied `darkPresentation`.

## 4. Tests and gate (spec: `route-appearance`)

- [x] 4.1 `DaylightPaletteContrastTest` gains the dark branch: night label contrast >= 4.5:1, night centre against its casing >= 1.25:1, night hue distance >= 25 deg from every road class.
- [x] 4.2 `:architecture:test` green (structure row count updated to 67).
- [x] 4.3 Native build compiles for all three ABIs: `:app:buildCMakeDebug[arm64-v8a]`, `[armeabi-v7a]`, `[x86_64]`.
- [x] 4.4 Revert-check: mutated `RouteColourGuard.TEXT_MIN` 4.5 -> 1.0; `RouteColourGuardTest.the shipped daylight default is allowed in daylight and refused in the dark` failed ("too light for the night label: Allowed", 6 tests / 1 failed), restored, re-ran `:core:testDebugUnitTest --tests RouteColourGuardTest --rerun-tasks` green.
- [ ] 4.5 On-device `pixel-check` verdict on a chosen colour in both presentations, and the night default read from a screenshot on a device/emulator.
