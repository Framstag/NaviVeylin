# Tasks — the updates section header wraps to two lines

LOOP-ROUTE: guidelines/UI.md §1

## 1. Red cases on HEAD

- [x] 1.1 Run the two geometry cases with the production code still on HEAD:
  `./gradlew :app:testMobileDebugUnitTest --tests
  "com.naviveylin.platform.mapmanager.MapUpdatesSectionTest.aSingleUpdateHeaderKeepsItsActionsOnOneLine"
  --tests
  "com.naviveylin.platform.mapmanager.MapManagerScreenOrderingTest.aSingleUpdateLeavesNoBlankBandBeforeTheBasemapSection"`.
  Verify: both XMLs `tests="1" failures="1" errors="0"` (timestamps `2026-12-29T15:46:59.704Z` and
  `2026-12-29T15:46:59.676Z`), retained as `evidence/red-TEST-MapUpdatesSectionTest.xml` and
  `evidence/red-TEST-MapManagerScreenOrderingTest.xml` and copied to the item evidence directory.

## 2. Compact header and boundary

- [x] 2.1 Split the header into a title/count row above an actions row with `maxLines = 1` on both
  action labels in `MapUpdatesSection.kt`; compact the updates section, update row and divider
  paddings and tighten `BasemapSection.kt`'s top padding and header row.
- [x] 2.2 Run `./gradlew :app:testMobileDebugUnitTest --tests
  "com.naviveylin.platform.mapmanager.MapUpdatesSectionTest" --tests
  "com.naviveylin.platform.mapmanager.MapManagerScreenOrderingTest"`. Verify: both XMLs
  `tests="10" failures="0" errors="0"` (timestamp `2026-12-29T15:45:42.549Z` and
  `2026-12-29T15:45:42.570Z`), retained as `evidence/green-TEST-MapUpdatesSectionTest.xml` and
  `evidence/green-TEST-MapManagerScreenOrderingTest.xml` and copied to the item evidence directory.

## 3. Evidence and archive before the gate

- [x] 3.1 Copy the four XMLs into `evidence/`, run
  `bash tools/loop/evidence-check.sh openspec/changes/fix-the-updates-section-header-wraps-to-two-lines --root .`,
  and confirm the delta classification in `tools/feature-list/specs.json` already names `map-updates`.
- [x] 3.2 Archive the change with `openspec archive --yes` before running the gate.
