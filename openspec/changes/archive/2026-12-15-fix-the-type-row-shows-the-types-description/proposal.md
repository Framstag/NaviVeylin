# The details dialog's Type row shows the type's description, not its identifier

## Why

The details dialog reads `Typ: tourism_hotel`: the `General/Type` row's value is the object type's technical
name, under a label the app translated (`DescriptionLabels.kt:104` maps the native key `Type` to
`description_label_type`).

- **Observed**: `app/src/main/java/com/naviveylin/platform/map/LocationDetailsSheet.kt:504-506` renders each
  entry's value verbatim (`text = descEntry.value`); only the label is localized.
- **Mechanism**: the value is published natively as the identifier.
  `app/src/main/cpp/libosmscout/libosmscout/src/osmscout/description/DescriptionService.cpp:144-158`
  (`GeneralDescriptionProcessor::Process`) adds the `Type` row with `buffer.GetType()->GetName()`, and
  `DescriptionService::GetDescription(buffer)` takes no language, so the row cannot be localized where it is
  built.
- **The description is already on the object the dialog holds**: `ObjectDescription.java:156`
  (`getObjectTypeDescription()`) carries it, filled by the bridge at
  `app/src/main/cpp/libosmscout/libosmscout-client-java/src/OSMScoutClient.cpp:4366` through
  `ResolveTypeDescription(DescriptionLanguageOf(data), …)` — the client's description language defaults to `en`
  (`:1535`) — and marshalled onto the object handed to the dialog at `:6202`. No Kotlin file read it before this
  change: `tools/look.sh 'objectTypeDescription'` answered 68 matches in 20 files, and the only Kotlin one among them
  is `DetailsResolver.kt`, which this change edits.
- **Root cause**: the `General/Type` row's value crosses the bridge as the type's technical name, and
  `DetailsResolver.filterDisplayEntries` — the one list both details views read their rows from
  (`core/src/main/java/com/naviveylin/core/details/DetailsResolver.kt:167`) — carried that value through
  unchanged, so a translated label sat over an untranslated identifier.
- **The requirement the defect contradicts**: `openspec/specs/enhanced-details-sheet/spec.md:56` already shows
  `Type: restaurant`, a shape no identifier produces — `map.ost:3979` declares `amenity_restaurant`, whose
  `DESC` at `:3976` is `en: "restaurant"`.
- **Red test** (red on HEAD `27b75db4`, before the fix; XMLs under `evidence/`):
  - `DetailsResolverTest.typeRowShowsTheTypeDescription` — tests=38 failures=1 (2026-12-15T01:16:21.372Z)
  - `LocationDetailsDialogComposeTest.typeRowShowsTheTypeDescriptionNotItsIdentifier` — tests=26 failures=1
    (2026-12-15T01:16:55.726Z)
  - `DetailsScreenTest.theTypeRowShowsTheTypeDescriptionRatherThanTheIdentifier` — tests=34 failures=1
    (2026-12-15T01:15:49.526Z)
- **Surface**: 4 cases added (2 `:core`, 1 `:app`, 1 `:auto`), 0 rewritten, 0 fixtures realigned —
  `tools/look.sh 'filterDisplayEntries'` (4 matches in 2 files before this change, 7 after) and
  `tools/look.sh 'objectTypeDescription'` (68 matches in 20 files before this change).
- **Route**: `guidelines/UIPhone.md §5` "Phone details dialog structure" owns the dialog's rows in this tree.

## What changes

1. `core/src/main/java/com/naviveylin/core/details/DetailsResolver.kt` — `filterDisplayEntries` gives the
   `General/Type` row the object's type description (`ObjectDescription.getObjectTypeDescription()`), and keeps
   the entry's own value when the type carries no description (null or blank).
2. `app/src/test/java/com/naviveylin/platform/map/LocationDetailsDialogComposeTest.kt`,
   `core/src/test/java/com/naviveylin/core/details/DetailsResolverTest.kt`,
   `auto/src/test/java/com/naviveylin/auto/details/DetailsScreenTest.kt` — one case per surface plus the
   resolver case, and the fallback case.
3. `guidelines/UIPhone.md §5` — the rule, next to the other row rules.
4. `openspec/specs/enhanced-details-sheet/spec.md` (through this change's delta) — one ADDED requirement states the
   Type row's value and the fallback. The shipped text is left alone: `:56`'s example `Type: restaurant` is
   unchanged and becomes true once the value rule holds, so no existing sentence needed rewriting.

## Impact

- Modules: `:core` (the one production file), `:app` and `:auto` test sources only.
- No submodule patch and no JNI change: the value the row needs is already on the object the bridge returns.
- Surfaces: the phone details dialog (the item's symptom) and the car details screen, which renders the same
  `displayEntries` list (`auto/src/main/java/com/naviveylin/auto/details/DetailsScreen.kt:707-713`) — one
  substitution, both rows correct, each surface proven by its own case.
- Additive: no API, signature or resource changes; rollback is a revert of this change's diff (the row returns
  to the identifier).

## Non-goals

- The car's row *titles* stay the raw native keys (`Type`, `Name`), which `guidelines/UIPhone.md:47` already
  records as the parity follow-up; `:auto` keeps its own `res/`.
- The app never calls `withDescriptionLanguage`, so descriptions resolve in the client's default `en`; wiring the
  device language into the client is a second mechanism and is not part of this defect.
