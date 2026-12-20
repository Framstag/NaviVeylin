# Design — one type label for the five type-showing surfaces

## Root cause

The bridge already resolves a localized type description (`objectTypeDescription` on `LocationEntry` and
`PoiEntry`, `getObjectTypeDescription()` on `ObjectDescription`), but the five row surfaces read the technical
type identifier instead — `ResultRowText.kt:68`, `SearchDialogPoiResults.kt:162`, `PoiResultsScreen.kt:310`,
`CandidatePickerSheet.kt:79` and `CandidatePickerScreen.kt:79` — and the native client is built without a
description language (`MapDownloadModule.kt:175`), so the builder's English default stands in even on a German
device.

## The single fix

A shared resolver in `core/.../search/TypeLabel.kt` (`typeLabel`, `poiTypeLabel`, `candidateTypeLabel`) trims and
returns the description, falling back to the technical name only when the description is empty or absent; the five
surfaces call it. `configureClient` passes the device language (`context.resources.configuration.locales[0].language`)
to `OSMScoutClientBuilder.withDescriptionLanguage`, so the resolved description is the reader's language.

## Blast radius

`core/src/main/java/com/naviveylin/core/search/TypeLabel.kt` (new), `ResultRowText.kt`,
`app/.../di/MapDownloadModule.kt`, `app/.../map/SearchDialogPoiResults.kt`,
`app/.../map/CandidatePickerSheet.kt`, `auto/.../search/PoiResultsScreen.kt`,
`auto/.../search/CandidatePickerScreen.kt`, the four test files that prove the cases, `guidelines/UI.md`
section 10, `tools/doc-routes.json`, and the three capability deltas under this change directory. No native or
submodule file changes.

## Rollback

Revert the production hunks and the change's delta specs; the added `TypeLabel.kt` and its cases go with them.
No schema, data or native ABI change is involved.

## Alternatives eliminated

- **Changing only `ResultRowText.kt`** leaves the two POI rows and both candidate pickers printing identifiers,
  which is the five-site symptom the item records.
- **Swapping the field at each site without one seam** lets the five copies drift; the bridge's own javadoc names
  the fallback contract and one resolver states it once.
- **Leaving the client's description language at the builder default** renders English descriptions on a German
  device even after the field is wired (`OSMScoutClientBuilder.java:45` pins `"en"`).
- **Patching the specs to accept the identifier** contradicts the example that has never matched its own norm and
  the `i18n-l10n` family that localizes display text at the frontend.

## Open decisions

none
