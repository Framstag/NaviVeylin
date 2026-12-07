# Tasks — the package structure is completed, and the metrics that keep it so

Epic #838. Each group names its parent spec. Slices 1–4 land before any file moves; slices 5–9 are the moves,
in the order that keeps every row's figure going down and never up.

## 1. The registry measures a package (spec: `backlog-sensors`)

- [x] 1.1 `tools/sensors/metrics/package-extent.sh` — one line per row of `architecture/structure.tsv` whose
  production directory exists: `<files>\t<module>\t<package>`; the row's command is the file itself. Verified by
  running it and recording that it prints 38 of the declaration's 43 rows (`:auto` `85\tauto\tcom.naviveylin.auto`,
  `:core` 52) — the four test-only rows and the one directory with no source are skipped by design, and the test
  trees are out of the scope.
- [x] 1.2 `tools/sensors/metrics/package-cohesion.sh` — the largest connected component of each row's
  same-package reference graph (a sibling file's declared top-level type name used unqualified), printed as
  `<share>\t<files>\t<members>\t<module>\t<package>`, emitting nothing for a row below the row's own `minFiles`
  floor (20 for blob, 15 for flat). Verified by the figures in `design.md` D2 and `evidence/sensors-first-run.log`:
  `:auto` 0.976 (83/85), `core.mapsource` 1.000, `app.data` 1.000, `:core` 0.846 (44/52).
- [x] 1.3 Three rows into `tools/sensors/sensors.json` — `package-extent` (`greater-than` 15, `consecutive` 1,
  fingerprint `module package`, `code-quality`), `package-blob` (share `greater-than` 0.85, `minFiles` 20),
  `package-flat` (share `below-floor` 0.60, `minFiles` 15), the three named in the pipeline's repository-row step.
  Each row also carries `roots` — this project's module-to-source-directory map — so the two engines name no
  module path and `tools/check-portability.sh` stays at its eight pre-existing leaks (the `held`/`open` role
  words in `tools/issues/lib.sh` and `answer.sh`, none of them this change's).
  Verified: `jq -r '.rows | length'` → 23, and `tools/sensors/tests/sensor-selftest.sh` green — all 105 cases,
  the workflow case's "the steps select every declared row" among them.
- [x] 1.4 Cases in `tools/sensors/tests/sensor-cases.sh` — the three names the spec's scenarios carry
  (`packageExtent#aPackageOverItsBoundIsOneIssue`, `packageCohesion#theLargestComponentShareIsTheMeasurement`,
  `packageCohesion#aRowBelowTheFileFloorReportsNothing`). Verified by the self-test's green run naming all three.
- [x] 1.5 Revert-check for the emission guard: mutate `package-cohesion.sh`'s floor test to `-ge 0` so a 2-file row
  is measured; `packageCohesion#aRowBelowTheFileFloorReportsNothing` fails (`expected nothing, got: 1.000\t2\t2`);
  restored byte-for-byte, re-run green. Recorded in `evidence/revert-check-emission-guard.log`.
- [x] 1.6 First live run, recorded: the three rows driven on the tree before any move — `run.sh`'s on-main guard
  refuses a live run from a branch worktree, so the row commands themselves are run and captured in
  `evidence/sensors-first-run.log`: five rows over 15 files (`:auto` 85, `:core` 52, `platform.map` 38, `data` 30,
  `mapsource` 20) and three rows over the blob floor (`mapsource` 1.000, `data` 1.000, `:auto` 0.976).

## 2. The check sees the row (spec: `package-structure`)

- [x] 2.1 `StructureReport` prints extent per row; `StructureReportTest`'s figures move with the two counts it
  asserts (rows, classified files) and no other assertion changes. Verified: `./gradlew :architecture:test`.
- [x] 2.2 Extent rule in `:architecture` — a row over the ceiling fails naming row, count and ceiling;
  row-subject entries in `architecture/baseline.tsv` (`row <module>⇥<package>`, four columns),
  read by `Baseline.kt` beside the file subject, refused stale at or below the ceiling. Three entries granted:
  `app.platform.map` 38, `app.data` 30, `core.mapsource` 20. Verified: `extentRule#aRowOverTheCeilingFails` and
  `baselineRule#aRowSubjectEntryGoesStaleWhenItsSplitLands` green; a run with the three entries removed is red
  naming the three rows.
- [x] 2.3 Interface rule — a `concept` or `feature` row declaring a Kotlin `interface` fails naming the file;
  `platform`/`shell` exempt. Verified: `InterfaceRuleTest#aConceptRowDeclaringAnInterfaceFails`,
  `interfaceRule#aPortRowDeclaringTheSameInterfacePasses`,
  `interfaceRule#aPlatformRowDeclaringACallbackInterfacePasses` green, and the eight `:core` interface files are
  listed by the red run before slice 5.1 moves them.
- [x] 2.4 Revert-checks, one per rule: mutate the extent comparison (ceil to `>=`) so a row at the ceiling is
  red → `ExtentRuleTest#aRowOverTheCeilingFails` fails; mutate the stale check away → the staleness case fails.
  Restore each, re-run green with `-PforceTests --no-build-cache`. Evidence under `evidence/`.
- [x] 2.5 Documentation: `guidelines/Structure.md` §3 (a row's extent and how a ceiling is granted), §4 (the
  ratchet baseline and the row subject), §6 (a green gate proves the ladder, never cohesion — the sensor rows
  own that, and the figure a reader can re-take); the three rows' paragraph in
  `guidelines/BacklogTooling.recipes.md` §9 and the row list in `guidelines/BacklogTooling.md` §9 (the sensors'
  own document pair — `guidelines/BacklogSensor.md` does not exist); `AGENTS.md`'s Documentation Map row for
  `Structure.md` and a new row for a package's bulk and cohesion. Verified by `tools/look.sh '^## '`,
  `tools/check-doc-routes.sh` and `tools/check-rule-routes.sh` (the two new rules routed in
  `tools/doc-routes.json` under five globs).

## 3. The `:auto` decision is written down (spec: `package-structure`)

- [x] 3.1 `guidelines/Structure.md` §1 records the staging state the epic settled: `:auto`'s nine `shell`
  packages, why a `platform` row is not available there yet (`:auto → :core` only, so a sibling `platform`
  import has no target), and named exit — the promotion change for `search`, `favourites`, `details`,
  `addressbook` and `settings` once their seam exists in `:core`. Verified by the section quoting this change
  and issue #838.

## 4. `:core` leaves the `concept` blob (spec: `package-structure`)

Six rows replace the one (design D5): `core.port` takes the interfaces and the types they speak, three `concept`
rows take the geometry, the follow policy and the guidance vocabulary, a fourth takes the observability
vocabulary, and one `platform` row takes the framework-bound kit. The kinds are measured, not preferred: a
`concept` row imports nothing of ours and a `feature` row imports `concept` and `port` only, so the nine symbols
`feature/navigation` and `feature/map` import must land in a `concept` or `port` row.

Every slice: the new row goes into `architecture/structure.tsv` **in the same commit as the move**, imports are
rewritten with no other edit, `./gradlew :core:compileDebugKotlin` (both flavors' source sets as affected), the
suites that name the moved symbols re-run by `--tests` filter, and the row's extent figure quoted in the task's
comment before and after. A slice's filtered run is taken with `-x :architecture:test`: that task is wired to
every module's test task (spec `architecture-test-suite`), and on a tree still over the ceiling its own live case
`StructureReportTest#greenRunPrintsFigures` is red by design until the last row of group 4 lands — the two
remaining `row-extent` violations are this change's measurement, not a regression of the slice.

- [x] 4.1 The interfaces leave: `AutoClientProvider`, `AutoFavoritesProvider`, `AutoLocationProvider`,
  `AutoSearchHistoryProvider`, `AutoSettingsProvider`, `CarSessionPresence`, `DrivingModeProvider` and the
  interface inside `NavigationViewModel.kt` move into the declared `core.port` row, with the types they speak
  (`AutoPosition` in `AutoLocationProvider.kt`, `AutoPositionUtil`, `AutoSettings`); the interface rule from 2.3
  is green afterwards (`interfaceRule#aConceptRowDeclaringAnInterfaceFails` finds nothing under `concept`), and
  the eight `:core` interface grants leave `architecture/baseline.tsv`. Verified: `./gradlew :core:compileDebugKotlin`
  `BUILD SUCCESSFUL`, and the gate's live report lists no violation for `core.port` (12 files, inside the ceiling)
  and none for the eight files that declared the interfaces (`evidence/group-4-core-split.log`).
- [x] 4.2 `core.geometry` — `ProjectionUtils`, `VehicleAnchor`, `VehicleMarkerGeometry`, `OverrunWindow`,
  `FollowDisplayState`, `FollowPrediction`, `GeoDistance`, `GpsMarkerPalette`; the row's kind `concept`. Verified:
  `:core` suites filtered by `*Projection*`, `*Anchor*`, `*Overrun*` — 50 tests, 0 failed
  (`evidence/group-4-core-split.log`); `com.naviveylin.core` 52 → 42 → 34 production files, `core.port` 12,
  `core.geometry` 8.
- [ ] 4.3 `core.follow` — `FollowRefreshPolicy`, `SpeedStaleness`, `SpeedZoomTable`, `FixFreshness`,
  `ZoomAnimation`, `ZoomWalk`; the row's kind `concept`. Verified: `./gradlew :core:testDebugUnitTest --tests '*Follow*'
  --tests '*Zoom*'`.
- [ ] 4.4 `core.guidance` — `Manoeuvre`, `ManoeuvreTurnTypes`, `ManoeuvreLabels`, `RouteLength`, `RouteRows`,
  `RouteStepGuidance`, `NavigationState`, `NavigationFailure`, `NavigationFailureMapping`, `CoordinateFormat`,
  `DistanceFormat`, `StringResolver`; the row's kind `concept` (`StringResolver` is a `fun interface`, which the
  interface rule does not read as a port). Verified: `:core` suites filtered by `*Route*`, `*Manoeuvre*`.
- [ ] 4.5 `core.diagnostics` — `DiagnosticsLog`, `DiagnosticsPlatform`, `LogLineCoordinates`, `EngineTimeSource`;
  the row's kind `concept`, because `feature/navigation` and `core.mapsource` import two of the four and a
  `feature` row may import `concept` and `port` only. Verified: `:core` suites filtered by `*Diagnostics*`.
- [ ] 4.6 `core.runtime` — `EngineDispatchers`, `NotificationIds`, `NativeTileDataCache`, `MapStyleLoadReporter`,
  `ShortLinkResolver`, `BasemapReloadNotifier`, `StartMapSelection`, `BundledMapStyles`, `CarMapViewportProvider`,
  `FreeDrivingStatusProvider`, `RenderBufferPool`, `GroupOrdering`; the row's kind `platform`, which no `feature`
  row imports. Verified: `./gradlew :core:testDebugUnitTest --tests '*Cache*' --tests '*Style*' --tests '*Link*'`.
- [ ] 4.7 The module root is empty: `ls core/src/main/java/com/naviveylin/core/*.kt` prints nothing, so the
  `com.naviveylin.core` row leaves `architecture/structure.tsv` in the same commit. Verified: the extent row no
  longer lists `com.naviveylin.core`, `grep -rn 'com.naviveylin.core\.' --include=*.kt app/src auto/src core/src`
  resolves with no unmatched import, and `./gradlew :architecture:test` reports the six rows' figures.

## 5. `:auto` becomes ten `shell` packages (spec: `package-structure`)

Every slice: one row into `architecture/structure.tsv` (kind `shell`, `may_import` `any`), the files moved, the
imports rewritten, `./gradlew :auto:compileDebugKotlin`, the car test suites filtered by the capability, and the
extent figure quoted before and after. Nothing may be left at `com.naviveylin.auto` when the last slice lands.
A slice's filtered run is taken with `-x :architecture:test`, for the reason the group-4 preamble states: the
gate's live case is red on this tree until the last row of group 5 lands, and that is the measurement.

- [ ] 5.1 `auto.host` — `RootScreen`, `SessionCarSurfaceHost`, `SessionHostGate`, `SessionScreenStack`,
  `SessionLog`, `CarHostGuards`, `CarScreenObservations`, `SafeScreen`, `TemplateRefresh`, `DeepLinkAction`,
  `AutoBack`, `HostInsets`, `CarListCapacityReader`. Verified: `./gradlew :auto:testDebugUnitTest --tests '*Session*'
  --tests '*Host*'` and the car host path's own cases; `blob` share falls from 0.94 by the moved count.
- [ ] 5.2 `auto.render` — `AutoMapRenderer*` (7 files), `RendererGate`, `RenderLoopSupervisor`, `CarMapViewport`,
  `AutoInitialViewport`, `AutoZoomController`, `MapPanHandler`, `CarDaylightApplier` (14 files). Verified:
  `./gradlew :auto:testDebugUnitTest --tests '*Renderer*'`. The nine surface files named below left this row in
  slice 5.8, because the row held 23 production files and the ceiling is 15.
- [ ] 5.3 `auto.map` — `MapScreen`, `MapScreenObservations`, `MapTemplateFactory`, `MapMenuMapper`,
  `MenuPageScreen`, `MenuEntryAction`, `MapStripActions`, `MapUnavailableOverlay`, `PaneOffset`,
  `ErrorOverlayScreen`, `CalculationStrip`. Verified: `./gradlew :auto:testDebugUnitTest --tests '*MapScreen*'
  --tests '*MapMenu*'`.
- [ ] 5.4 `auto.navigation` — `NavigationSession`, `NavigationSessionSeams`, `NavigationScreen`,
  `NavigationScreenActions`, `NavigationScreenObservations`, `NavigationTemplateFactory`,
  `NavigationTemplateMapper`, `NavigationManagerController`, `FreeDrivingScreen`,
  `FreeDrivingScreenObservations`, `FreeDrivingRestoreGate`, `RouteCalculatingScreen`,
  `RouteDescriptionScreen`, `FailureNoticeText`. Verified: `./gradlew :auto:testDebugUnitTest --tests '*Navigation*'
  --tests '*FreeDriving*'`.
- [ ] 5.5 `auto.search` — `SearchScreen`, `SearchScreenMapper`, `SearchHistoryScreen`, `PoiSearchScreen`,
  `PoiResultsScreen`, `PoiFilterScreen`, `CandidatePickerScreen`, `VehicleAnchorPickerScreen`,
  `OverspeedDeltaPickerScreen`. Verified: `./gradlew :auto:testDebugUnitTest --tests '*Search*' --tests '*Picker*'`.
- [ ] 5.6 `auto.favourites`, `auto.details`, `auto.addressbook` — three rows in one slice:
  `FavoritesScreen*`, `DetailsScreen*`, `AddressBook*`. Verified: `./gradlew :auto:testDebugUnitTest --tests '*Favorites*'
  --tests '*Details*' --tests '*AddressBook*'`.
- [ ] 5.7 `auto.settings` — `PreferencesScreen*`, `PreferenceChoiceScreen`, `PreferencesTopicScreen`,
  `SettingsLoadGuard`, `AboutScreen`, `DiagnosticsScreen`. Verified: `./gradlew :auto:testDebugUnitTest --tests
  '*Preferences*' --tests '*About*'`, and `ls auto/src/main/java/com/naviveylin/auto/*.kt` is empty, so the
  module root carries no file and its `structure.tsv` row is removed in the same commit.
- [ ] 5.8 `auto.surface` — the drawing kit, and the tenth row the extent ceiling forced: `SurfaceLayout`,
  `SurfaceIndicators`, `SurfaceAttribution`, `CarStyleApplier`, `CarStyleLoadNotifier`, `CarGlyphs`,
  `ManeuverGlyphs`, `StreetNameLabel`, `StreetNameUpdater` (9 files) leave `auto.render`, which keeps the loop,
  the gate, the viewport and the controller (14). Verified: `./gradlew :auto:testDebugUnitTest --tests '*Surface*'
  --tests '*Style*' --tests '*StreetName*'`, and `tools/sensors/run.sh --only package-extent` reports no row over
  15 but the three granted.

## 6. Closing figures (spec: `package-structure`)

- [ ] 6.1 Re-take every figure: `architecture/structure.tsv` rows (43 → 56), `StructureReportTest`'s classified
  files, `architecture/baseline.tsv` (4 entries — the three row grants and the one file exemption the `:core`
  split created, no stale), the three sensor rows' verdicts (no row over 15
  files except the three granted entries; no blob share over 0.85), and the two suites' green runs. Record in
  `evidence/` with the commands.
- [ ] 6.2 The gate over both flavors — `tools/gate.sh` (or `./gradlew build` plus `:architecture:test`), green,
  with the three sensor rows' live run recorded beside it. Archive the change; the epic closes with the figures.