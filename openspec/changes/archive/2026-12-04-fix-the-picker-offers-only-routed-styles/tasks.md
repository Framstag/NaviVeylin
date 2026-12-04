# Tasks — the picker offers only the stylesheets that draw the route

- LOOP-ROUTE: guidelines/MapStyling.md §16

## 1. The red case, first

- [x] 1.1 `BundledMapStylesRouteCaseTest` in `app/src/test/java/com/naviveylin/data/`:
      `everySelectableStyleIncludesTheRouteModule` reads `stylesheets/<style>.oss` from the merged assets for every
      `BundledMapStyles.USER_SELECTABLE` name and asserts each carries `MODULE "include/route"`;
      `everyBundledStyleWithoutTheRouteModuleIsNotSelectable` asserts the converse for `BundledMapStyles.ALL`.
- [x] 1.2 Verified red against the base commit `2b1e99173e7e38453f25df6878480a4a39010238`'s expression
      (`USER_SELECTABLE = ALL.filterNot { it == BASEMAP_STYLE_NAME }`):
      `./gradlew :app:testMobileDebugUnitTest --tests 'com.naviveylin.data.BundledMapStylesRouteCaseTest'` —
      `tests="2" failures="2" errors="0"`, both cases naming the five styles that draw no route;
      `evidence/red-on-head.xml` and `evidence/red-on-head.log`.

## 2. The offered set

- [x] 2.1 `core/src/main/java/com/naviveylin/core/BundledMapStyles.kt`: `USER_SELECTABLE` becomes
      `listOf("cycle", "standard", "winter-sports")` with its KDoc naming the route module and the guard; added
      `selectable(available: List<String>): List<String> = available.filter { it in USER_SELECTABLE }`.
- [x] 2.2 Verified: `BundledMapStylesRouteCaseTest` green — `tests="2" failures="0" errors="0"`,
      `evidence/cases-guard.xml`.
- [x] 2.3 `architecture/src/test/kotlin/com/naviveylin/architecture/StructureReportTest.kt`: the census the report
      asserts moves `files=868` → `files=869`, because the guard's own source file is the one file the change
      adds. Verified: `:architecture:test` green, `evidence/structure-report.xml`.

## 3. The two surfaces that read a live list

- [x] 3.1 `app/src/main/java/com/naviveylin/ui/map/MapCanvasViewModelSettings.kt`: `wireMapStyles` reads
      `BundledMapStyles.selectable(client.getAvailableStyleSheets())`, and `basemap-render` stays out by the same
      function.
- [x] 3.2 `auto/src/main/java/com/naviveylin/auto/PreferencesScreen.kt`: `stylesLoaderFor` returns
      `BundledMapStyles.selectable(...)` for the live answer and `USER_SELECTABLE` for the bundled fallback.
- [x] 3.3 Added `availableStyleSheetsOfferOnlyTheStylesThatDrawTheRoute` to
      `app/src/test/java/com/naviveylin/ui/map/MapCanvasViewModelStyleTest.kt`: the fake client reports
      `BundledMapStyles.ALL`, the picker's list is `USER_SELECTABLE`, and `public-transport` is absent.
- [x] 3.4 Verified: `MapCanvasViewModelStyleTest` green (`evidence/cases-picker.xml`) and
      `./gradlew :auto:testDebugUnitTest --tests '*Preferences*'` green (`evidence/cases-auto-preferences-*.xml`).
- [x] 3.5 Realigned the doc comments that described the old set: `MapTopic.kt` (the options come from
      `USER_SELECTABLE`'s route-capable set, held by `BundledMapStylesRouteCaseTest` — no longer "a literal list
      kept in sync with the packaged top-level `*.oss` files") and
      `SettingsSurfaceTest.theStyleRowOpensItsSelectionSurface` (spec scenario name).
- [x] 3.6 Verified: `SettingsSurfaceTest` green, `evidence/cases-settings-surface.xml`.

## 4. The rule's own texts

- [x] 4.1 `guidelines/MapStyling.md` §16: one bullet stating that the offered set is the stylesheets carrying
      `MODULE "include/route"`, that both surfaces cut the live device list through
      `BundledMapStyles.selectable`, and that `BundledMapStylesRouteCaseTest` holds the pair together; the
      `basemap-render` bullet beside it now says the set is what keeps it out.
- [x] 4.2 `openspec/changes/fix-the-picker-offers-only-routed-styles/specs/map-styles/spec.md`: the delta that
      replaces "All bundled styles are selectable" with "Only route-capable styles are selectable", four scenarios,
      each naming its case.
- [x] 4.3 Ran the revert-check on the guard: `USER_SELECTABLE` restored to
      `ALL.filterNot { it == BASEMAP_STYLE_NAME }`, `everySelectableStyleIncludesTheRouteModule` failed naming the
      five styles, the file restored and the pair green again — `evidence/revert-check.log`, the same run as 1.2.

## 5. The change's own evidence, then the archive, then the gate

- [x] 5.1 XMLs and logs copied into `evidence/`, and
      `bash tools/loop/evidence-check.sh openspec/changes/fix-the-picker-offers-only-routed-styles --root .`
      run from the change root.
- [x] 5.2 Confirmed `tools/feature-list/specs.json` names `map-styles` (it does, `map-appearance`, phone and car),
      so the delta introduces no unnamed id.
- [x] 5.3 Archived the change with `openspec archive --yes` from the change root.
