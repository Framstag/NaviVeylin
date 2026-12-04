# Design — the picker offers only the stylesheets that draw the route

- LOOP-ROUTE: guidelines/MapStyling.md §16

## Root cause

`core/src/main/java/com/naviveylin/core/BundledMapStyles.kt:38` (the base commit's line; the constant stands at line 47
in this diff):

```kotlin
val USER_SELECTABLE: List<String> = ALL.filterNot { it == BASEMAP_STYLE_NAME }
```

The set is the packaged top-level stylesheets minus the basemap's internal one — a statement about the APK, not
about what a stylesheet can draw. `include/route.oss` is the only place `[TYPE _route]`, `[TYPE _track]`,
`TYPE _favorite` and `SYMBOL route_start`/`route_end` are defined (`:34`, `:64-65`, `:76-77`), and only
`standard.oss:327`, `cycle.oss:343` and `winter-sports.oss:281` include it, so five of the eight offered styles
draw no route at all.

The one mechanism: the offered set is derived from the packaged set instead of from the set that can draw the
active route, and nothing compares the two.

## The single fix

Three edits, one rule:

1. `BundledMapStyles.USER_SELECTABLE` becomes the three stylesheets that carry the include, keeping `ALL` (the
   packaged set, which `AssetCopierTest.bundlesEveryTopLevelStyleSheet` holds to the submodule) unchanged:
   `listOf("cycle", "standard", "winter-sports")`.
2. `BundledMapStyles.selectable(available)` is the one place a live list from the device meets that set
   (`available.filter { it in USER_SELECTABLE }`), so neither surface keeps a filter of its own: the phone's
   `wireMapStyles` (`app/src/main/java/com/naviveylin/ui/map/MapCanvasViewModelSettings.kt:637`) and the car's
   `stylesLoaderFor` (`auto/src/main/java/com/naviveylin/auto/PreferencesScreen.kt:178`) call it.
3. `guidelines/MapStyling.md` §16 gains the rule beside the bullet that already says how `basemap-render` is kept
   out of the picker (`:142-144`), and `map-styles`'s first requirement states the narrower set.

The guard is `BundledMapStylesRouteCaseTest`: it reads the packaged stylesheets out of the merged assets and
holds both directions — every offered style carries `MODULE "include/route"`, and every bundled style without it
is not offered. That pair is what makes the sixth style a red case instead of a user's report.

## Why not the alternatives

- **A — add `MODULE "include/route"` to the five.** Not eliminated by evidence: it was the recommendation when the
  item was re-investigated. It is not taken because the owner recorded B on 2026-11-06
  (`ITEM_DECISION`, `decision: Option B`), and the two readings need different files and different specs.
- **C — make route and marker drawing style-independent.** Larger and changes the render contract; excluded by the
  same recorded decision.

## Blast radius

- `core/src/main/java/com/naviveylin/core/BundledMapStyles.kt` — the constant's value, its KDoc and one function.
- `app/src/main/java/com/naviveylin/ui/map/MapCanvasViewModelSettings.kt` — `wireMapStyles` filters through the new
  function instead of filtering `basemap-render` by hand.
- `auto/src/main/java/com/naviveylin/auto/PreferencesScreen.kt` — `stylesLoaderFor` cuts the live list the same way.
- `app/src/main/java/com/naviveylin/ui/settings/specs/MapTopic.kt` — doc comment only: it described the offered set
  as "a literal list kept in sync with the packaged top-level `*.oss` files", which stops being true.
- `guidelines/MapStyling.md` §16 — one bullet, no heading and no priced section changes.
- `openspec/specs/map-styles/spec.md` — via the delta; the requirement's name and body change, its three
  scenarios are replaced by four that name cases.
- Tests: one new class (`BundledMapStylesRouteCaseTest`, two cases), one case added to
  `MapCanvasViewModelStyleTest`, one doc comment realigned in `SettingsSurfaceTest`.
- `architecture/src/test/kotlin/com/naviveylin/architecture/StructureReportTest.kt` — the census the report asserts
  moves 868 → 869: the guard class is a source file, and the report counts every main and test source of the three
  modules. No declaration row and no baseline exemption changes, because the guard sits in `com.naviveylin.data`,
  whose platform row already exists.
- `FakeOSMScoutClient.availableStyleSheetNames` already defaults to `USER_SELECTABLE`, so the fake follows the
  constant without an edit.

Not touched: the stylesheets themselves (the five stay bundled and loadable), the persisted-selection path, the
submodule pointer, `BundledMapStyles.ALL`.

## Rollback

Revert the four code edits; the constant is the only behaviour carrier, so restoring
`ALL.filterNot { it == BASEMAP_STYLE_NAME }` and the two inline filters returns the tree to the base's picker. The
five stylesheets are untouched, so a revert needs no submodule work.

## Risk taken with the decision

A user whose persisted style is one of the five keeps rendering it on start (`Persisted style applied on start` is
unchanged, `ALL` is unchanged) and simply cannot re-choose it, or choose it on the other surface. Nothing reports
that state; the item's decision accepted the loss of the five styles as its cost.
