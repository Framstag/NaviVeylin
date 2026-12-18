<!-- reconstructed: 2026-12-18 from issue #1327, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# A result row prints an object type's technical name where the stylesheet's translation belongs

## Why

- **Observed** ✗: a row states an object type's identifier from the stylesheet where the name in the reader's language belongs. A phone search whose label repeats reads `shop_supermarket · 58454`; a phone POI result reads `tourism_hotel · 3,4 km`; a car POI result reads `tourism_hotel · 3,4 km`; both candidate pickers read the raw identifier as the candidate's type. Five sites, three packages, two
- **Defect is in the spec** ⊨: `openspec/specs/location-search/spec.md:70` and its scenario at `:79` name `objectTypeName` as a normative field, and the same scenario's example 20 words later reads `"restaurant · 44139 · Dortmund"` (`:80`). No `TYPE` in the shipped stylesheets is named `restaurant` — `map.ost:3979` declares `amenity_restaurant`, whose `DESC` at `:3976` gives `en: "restaurant"`. So
- **Class is improvement, not bug** ℹ: no shipped requirement forbids showing an identifier, and this one mandates it, so the code is not in breach — the sentence that must change is the spec's. The `i18n-l10n` requirements of the same shape (`:116` category names, `:130` navigation text, `:272` description labels — each "localized at the frontend", and `:203` "SHALL NOT show the identifier itself
- **Evidence the data is there** ⊨: `map.ost:10544` declares `TYPE tourism_hotel` and `:10549` its `DESC` — `en: "hotel"`, `de: "Hotel"`; the four stylesheets carry 1432 `DESC` lines between them, resolved per language with an English fallback (`TypeConfig.cpp:303`, `GetLocalizedDescription`). The bridge already puts the resolved value on every entry these surfaces read — `LocationEntry.objectType
- **Sites** ℹ: `core/src/main/java/com/naviveylin/core/search/ResultRowText.kt:68` (`objectTypeName` in the detail line — phone Places list, phone route picker, and every caller of `rowDetail`); `app/src/main/java/com/naviveylin/platform/map/SearchDialogPoiResults.kt:162` (`entry.objectType` through `poi_result_format`); `auto/src/main/java/com/naviveylin/auto/search/PoiResultsScreen.kt:310` (`poi
- **The change carries it** ⊨: `fix-a-row-states-its-types-localized-name` — `openspec validate … --strict` valid, and `tools/check-change-readiness.sh openspec/changes/fix-a-row-states-its-types-localized-name` → `LOOP-CHANGE-READY: ok`. It corrects `location-search` "Result item display" (every shipped scenario repeated, the `:80` example true of the norm for the first time), adds the durable ru
- **The sweep found a second spec** ⊨: 194 specs scanned for a requirement naming a data field as display text, and `location-search` is not alone. `openspec/specs/precise-location-results/spec.md:30` and `:46` mandate `objectTypeName = "restaurant"` as the shown detail — the same illusion — and `:61` lists the identifier as the displayed data source; that capability is a MODIFIED delta in the cha
- **Second half** ℹ: no caller sets the description language. `osmscout-client-java/src/main/java/com/framstag/libosmscout/client/OSMScoutClientBuilder.java:45` pins `descriptionLanguage = "en"` and `withDescriptionLanguage` (`:194`) has no caller in `app/`, `auto/` or `core/`, so swapping the field alone still renders `hotel` on a German phone where the stylesheet offers `Hotel`. The change decid
- **Scope** ℹ: the five sites above. `poiDisplayLabel`'s `(unnamed)` fallback (`core/…/search/PoiRowText.kt:34`) is a separate untranslated literal and out of scope; the type *artwork* path (`SearchRowIcons`, `rememberRowTypeIcon`) keys on the identifier on purpose and is untouched.
<!-- fingerprint: 4ff9ac0e6e34f8460c3208cd35c328e133521f6981df29bddee4c67b2f7147ea -->
<!-- tier: b -->
<!-- change: fix-a-row-states-its-types-localized-name -->

<!-- prio: band=p3 score=6 sev=2 reach=2 conf=2 occ=1 basis=6dc8fe46124db9da96a79dabe2137b12aa5e7286453051e77b52ee79ac27dd2b at=2026-12-12 -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1327 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/fix-a-row-states-its-types-localized-name`.
