# Tasks — a result row shows its object type in the reader's language

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/UI.md` section 10 for the rule this change adds.

## 1. The red case, before the fix

- [x] 1.1 `core/src/test/java/com/naviveylin/core/search/ResultRowTextTest.kt` — add
      `aDuplicateRowNamesTheTypeByItsDescription`: a duplicate row carrying `objectTypeDescription = "Restaurant"`
      and `objectTypeName = "amenity_restaurant"` shows `Restaurant · 44139`.
      Verify: the case fails on base `220f852b7f8ea8d55a06ba5c840f15f0edeb7872` with
      `expected:<[R]estaurant · 44139> but was:<[amenity_r]estaurant · 44139>` —
      `evidence/red-on-HEAD-ResultRowTextTest.xml` (`XML tests=18 failures=1`, `2026-12-17T09:49:47.211Z`).

## 2. The shared resolver and the five surfaces

- [x] 2.1 `core/src/main/java/com/naviveylin/core/search/TypeLabel.kt` — add `typeLabel`, `poiTypeLabel` and
      `candidateTypeLabel`; description first, technical name only when the description is absent or blank.
      Verify: `TypeLabelTest` (`theDescriptionWinsOverTheTypeName`, `anEmptyDescriptionFallsBackToTheTypeName`).
- [x] 2.2 `core/.../search/ResultRowText.kt`, `app/.../map/SearchDialogPoiResults.kt`,
      `auto/.../search/PoiResultsScreen.kt`, `app/.../map/CandidatePickerSheet.kt` and
      `auto/.../search/CandidatePickerScreen.kt` — read the type through the shared resolver.
      Verify: `ResultRowTextTest`, `PoiRowTextTest`, `CandidatePickerScreenTest` (focused green XMLs under
      `evidence/`).
- [x] 2.3 `app/.../di/MapDownloadModule.kt` — pass the device language to `withDescriptionLanguage`.
      Verify: `MapDownloadModuleClientConfigTest.carriesTheDescriptionLanguageToTheBuilder` (focused green XML
      under `evidence/`).
- [x] 2.4 Revert-check: one mutation to `TypeLabel.typeLabel` (return the technical name before the description)
      makes `ResultRowTextTest#aDuplicateRowNamesTheTypeByItsDescription` fail with
      `expected:<[R]estaurant · 44139> but was:<[amenity_r]estaurant · 44139>` — `XML tests="20" failures="2"`
      (`2026-12-20T02:00:37.852Z`), plus `PoiRowTextTest` `tests="6" failures="1"` and `TypeLabelTest`
      `tests="5" failures="3"` (`evidence/mutation-*.xml`); after the exact restore (marker count `0`) the
      forced green re-run gives `tests="20" failures="0"` (`2026-12-20T02:00:54.159Z`), `tests="6" failures="0"`
      and `tests="5" failures="0"` (`evidence/green-*.xml`).

## 3. Documents and evidence

- [x] 3.1 `guidelines/UI.md` section 10 and `tools/doc-routes.json` — the named rule and the two route rows.
      Verify: `tools/check-rule-routes.sh` and `tools/tests/check-rule-routes-selftest.sh`.
- [x] 3.2 Capability deltas for `location-search`, `precise-location-results` and `i18n-l10n`; the corrected
      requirement bodies and scenarios.
      Verify: `openspec validate fix-a-row-states-its-types-localized-name --strict`.
- [x] 3.3 `bash tools/loop/evidence-check.sh openspec/changes/fix-a-row-states-its-types-localized-name --root .`
      and `tools/check-openspec-hygiene.sh`.
