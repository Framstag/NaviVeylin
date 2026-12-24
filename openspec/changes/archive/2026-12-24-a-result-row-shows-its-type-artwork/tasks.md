# Tasks — a phone search result row shows its type artwork in its own colours

Reference: `proposal.md`, `design.md`, and `guidelines/UIPhone.md` §6a.

## 1. The red case, before the fix

- [x] 1.1 `app/src/test/java/com/naviveylin/platform/map/SearchResultRowArtworkRasterTest.kt` — add
      `the row's leading slot keeps the type artwork's own colours`: a two-colour red/green type
      icon rendered in `SearchResultItem` must leave red and green artwork pixels in the frame.
      Verify: fails on base `6a1e6ef01aa7be92dc02474f72e850d84b74e09e` with
      `expected red artwork pixels, got red=0 green=0` — XML `tests="1" failures="1"`
      (`2026-12-24T16:20:45.612Z`), `evidence/TEST-SearchResultRowArtworkRasterTest.red-on-head.xml`.

## 2. The fix and its guard

- [x] 2.1 `core/src/test/java/com/naviveylin/core/platform/SearchRowIconsTest.kt` — add
      `Multi-colour artwork keeps its colours through the conversion`: red left half and blue
      right half survive `SearchRowIcons.resolve`, asserting pixel `(0,0)` red and `(59,0)` blue.
      Verify: forced green XML `tests="6" failures="0"` (`2026-12-24T16:24:40.301Z`),
      `evidence/TEST-SearchRowIconsTest.green.xml`; `ResultMarkingsTest` green XML `tests="10"
      failures="0"` (`2026-12-24T16:24:30.278Z`), `evidence/TEST-ResultMarkingsTest.green.xml`.
- [x] 2.2 `core/src/main/java/com/naviveylin/core/platform/ResultMarkings.kt` and
      `app/src/main/java/com/naviveylin/platform/map/SearchDialog.kt` — render/cache the marking in
      the requested primary colour and draw type artwork untouched; the phone row drops the whole
      `Image` tint.
      Verify: `SearchResultRowArtworkRasterTest` green XML `tests="1" failures="0"`
      (`2026-12-24T18:47:54.143Z`), `evidence/TEST-SearchResultRowArtworkRasterTest.green.xml`;
      `SearchResultRowComposeTest` green XML `tests="6" failures="0"`
      (`2026-12-24T16:24:31.697Z`), `evidence/TEST-SearchResultRowComposeTest.green.xml`.
- [x] 2.3 Revert-check, one mutation each (marker count restored to 0, forced green re-run after):
      - `SearchRowIcons.kt` mutation `it.reversedArray()` makes
        `SearchRowIconsTest.Multi-colour artwork keeps its colours through the conversion` fail with
        `expected:<-65536> but was:<-16776961>` — XML `tests="6" failures="1"`
        (`2026-12-24T16:21:46.541Z`), `evidence/TEST-SearchRowIconsTest.mutation.xml`; restored,
        green XML `tests="6" failures="0"` (`2026-12-24T16:24:40.301Z`).
      - `SearchDialog.kt` mutation re-adds `ColorFilter.tint(primary)` on the leading `Image` and
        makes `SearchResultRowArtworkRasterTest.the row's leading slot keeps the type artwork's own
        colours` fail with `expected red artwork pixels, got red=0 green=0` — XML
        `tests="1" failures="1"` (`2026-12-24T16:22:32.096Z`),
        `evidence/TEST-SearchResultRowArtworkRasterTest.mutation.xml`; restored, green XML
        `tests="1" failures="0"` (`2026-12-24T18:47:54.143Z`).

## 3. Documents and evidence

- [x] 3.1 `guidelines/UIPhone.md` §6a — only the marking is tinted with the primary colour; the
      type artwork keeps the stylesheet's own colours.
      Verify: `tools/check-rule-routes.sh` and `tools/check-doc-routes.sh`.
- [x] 3.2 Capability delta `openspec/changes/a-result-row-shows-its-type-artwork/specs/location-search/spec.md`.
      Verify: `openspec validate a-result-row-shows-its-type-artwork --strict` and
      `tools/check-openspec-hygiene.sh`.
- [x] 3.3 `bash tools/loop/evidence-check.sh openspec/changes/a-result-row-shows-its-type-artwork --root .`
      and archive the change.
