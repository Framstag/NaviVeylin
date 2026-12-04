# Fix: the style picker offers only the stylesheets that draw the route

- LOOP-ROUTE: guidelines/MapStyling.md §16

## Why

**Observed.** `app/src/main/cpp/libosmscout/stylesheets/include/route.oss` is the only definition site of the
active route: `SYMBOL route_start` (`:34`), `[TYPE _route]` (`:64-65`), `[TYPE _route_start]` / `[TYPE _route_end]`
(`:76-77`), and the `_track`, `_favorite` and `_search_selected` rules beside them. Only three top-level
stylesheets include it — `standard.oss:327`, `cycle.oss:343`, `winter-sports.oss:281`. The other five bundled
styles (`boundaries`, `coastlines`, `motorways`, `public-transport`, `railways`) include nothing, and
`public-transport.oss:4` is the tell: it declares `GROUP _route` in its `ORDER WAYS` block without a rule to put
in it. `BundledMapStyles.USER_SELECTABLE`
(`core/src/main/java/com/naviveylin/core/BundledMapStyles.kt:38`) offers all eight anyway:
`ALL.filterNot { it == BASEMAP_STYLE_NAME }`.

**The mechanism, in one sentence.** The offered set is derived from what is *bundled* instead of from what can
*draw a route*, so five of the eight selectable styles render a navigation with no route line, no start/end pins,
no GPX track and no favourite or selected-search marker.

**The item's decision, recorded 2026-11-06.** Option B: drop the partial styles from the picker. Option A (add
`MODULE "include/route"` to the five) was recommended at the time, C (style-independent route drawing) changed the
render contract; the owner chose B, so the five styles stay bundled and selectable by no surface.

**The red test.** `BundledMapStylesRouteCaseTest.everySelectableStyleIncludesTheRouteModule`
(`app/src/test/java/com/naviveylin/data/BundledMapStylesRouteCaseTest.kt`), red on the base commit
`2b1e99173e7e38453f25df6878480a4a39010238` — `evidence/red-on-head.log`, XML `tests=2 failures=2`: five of the
eight offered styles carry no `MODULE "include/route"`.

## What Changes

- **Modified capability**: `map-styles` — one renamed and rewritten requirement, `Only route-capable styles are
  selectable`, with four scenarios that each name the case that holds them.
- **Code**: `BundledMapStyles.USER_SELECTABLE` becomes the three route-capable stylesheets and gains
  `selectable(available)`; the phone's `wireMapStyles` and the car's `stylesLoaderFor` cut their live device list
  through it, so neither surface keeps a filter of its own.
- **Guard**: `BundledMapStylesRouteCaseTest` compares the offered set with the packaged stylesheets in both
  directions; `MapCanvasViewModelStyleTest` gains the live-list case; the architecture report's file census moves
  868 → 869 for the new source file.
- **Rule**: `guidelines/MapStyling.md` §16 states the offered set and the guard beside the `basemap-render` bullet.

**What the item delivers.** `USER_SELECTABLE` becomes the three stylesheets that carry the module;
`BundledMapStyles.selectable(available)` cuts a live list from the device to it; the phone map and the car
preferences loader both read that one function; a host guard compares the offered set with the packaged
stylesheets from both sides; and one guideline bullet and one `map-styles` requirement say so.

**Surface.** `tools/look.sh 'USER_SELECTABLE|getAvailableStyleSheets|availableStyleSheetNames'` — 47 matches in 28
files. The text that asserts the offered set is three production files (`BundledMapStyles.kt`,
`MapCanvasViewModelSettings.kt`, `auto/PreferencesScreen.kt`); the rest are the two data-driven pickers that read
`USER_SELECTABLE`, the fake client's default list, the tests that iterate the set, and the archive. Cases: two
added (`BundledMapStylesRouteCaseTest`), one added in `MapCanvasViewModelStyleTest`, one doc comment realigned
(`SettingsSurfaceTest`), and `MapTopic.kt`'s doc comment realigned. The change also moves the architecture
report's file census from 868 to 869, because the guard class is the one source file the change adds.

**What this changes for a user.** A user who had one of the five styles selected keeps it: the style is still
bundled, still loads, and `Persisted style applied on start` still applies it (`BundledMapStyles.ALL` is
unchanged). The picker and the car options no longer list it, and picking one of the remaining three is the only
way to change style.
