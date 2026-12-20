# Proposal — a result row shows its object type in the reader's language

- LOOP-ROUTE: guidelines/UI.md §10

## Why

**Root cause.** Five row surfaces show the object type identifier instead of the description the stylesheet
carries for the reader's language: `core/src/main/java/com/naviveylin/core/search/ResultRowText.kt:68` (phone
Places list and route picker through `rowDetail`), `app/src/main/java/com/naviveylin/platform/map/SearchDialogPoiResults.kt:162`,
`auto/src/main/java/com/naviveylin/auto/search/PoiResultsScreen.kt:310`,
`app/src/main/java/com/naviveylin/platform/map/CandidatePickerSheet.kt:79` and
`auto/src/main/java/com/naviveylin/auto/search/CandidatePickerScreen.kt:79`. The native bridge already puts the
resolved `objectTypeDescription` on every entry these surfaces read, and the client is built without a description
language (`app/src/main/java/com/naviveylin/di/MapDownloadModule.kt:175`), so it resolves against the builder's
English default even on a German phone.

**Spec contradiction (issue #1327).** `openspec/specs/location-search/spec.md:70` names `objectTypeName` as the
normative field and its scenario example at `openspec/specs/location-search/spec.md:80` reads `"restaurant · 44139 · Dortmund"`, which is the localized
description rather than any shipped `TYPE` identifier (the stylesheet declares `amenity_restaurant` with
`en: "restaurant"`). `openspec/specs/precise-location-results/spec.md:30` and
`openspec/specs/precise-location-results/spec.md:46` repeat the same illusion.
The class is improvement, not bug: no shipped requirement forbids showing an identifier, and this one mandates it.

**Evidence, verified against the tree.** `openspec/specs/location-search/spec.md:70` still reads
`objectTypeName`, the five production sites still print the raw identifier, and the stylesheet data carries the
descriptions (`LocationEntry.objectTypeDescription`, `PoiEntry.objectTypeDescription`,
`ObjectDescription.getObjectTypeDescription()`). The red case
`ResultRowTextTest#aDuplicateRowNamesTheTypeByItsDescription` fails on base
`220f852b7f8ea8d55a06ba5c840f15f0edeb7872` with `expected:<[R]estaurant · 44139> but was:<[amenity_r]estaurant · 44139>`
— XML `tests="18" failures="1"` (`2026-12-17T09:49:47.211Z`),
`evidence/red-on-HEAD-ResultRowTextTest.xml`.

**Owning capability and guideline.** `openspec/specs/location-search/spec.md` ("Result item display"),
`openspec/specs/precise-location-results/spec.md` ("Disambiguation fields on duplicate results") and
`openspec/specs/i18n-l10n/spec.md` own the rule; `guidelines/UI.md` section 10 "Internationalisation /
Localisation" carries the rule this change adds.

**Surface counted before the plan.** `tools/look.sh 'objectTypeName' --path core` reports 13 matches in 3 files
after the change (2 files before), and `tools/look.sh 'objectTypeDescription' --path app` reports 67 matches in 19
files; the delta changes 5 production sites in 3 packages, one shared resolver, 4 cases added, 2 case fixtures
realigned, one guideline rule, and two rule-route rows.

surface: 5 production sites over 3 packages, 1 shared resolver, 4 cases added, 2 cases rewritten, 1 guideline rule — `tools/look.sh 'objectTypeName' --path core` (13 matches in 3 files) and `tools/look.sh 'objectTypeDescription' --path app` (67 matches in 19 files)

## What changes

- `core/src/main/java/com/naviveylin/core/search/TypeLabel.kt` — one shared `typeLabel(description, name)` and the
  POI/candidate readers, returning the description and falling back to the technical name only when it is absent.
- `core/src/main/java/com/naviveylin/core/search/ResultRowText.kt` and the four other surfaces — each reads the
  type through the shared resolver instead of the raw identifier.
- `app/src/main/java/com/naviveylin/di/MapDownloadModule.kt` — builds the native client with the device language as
  its description language.
- `openspec/specs/location-search/spec.md` and `openspec/specs/precise-location-results/spec.md` — corrected
  deltas; `openspec/specs/i18n-l10n/spec.md` — the durable requirement and its scenarios.
- `guidelines/UI.md` section 10 and `tools/doc-routes.json` — the named rule and the two route rows that reach it.
