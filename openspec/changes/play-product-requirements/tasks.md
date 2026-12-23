# Tasks — Play Product Requirements: memory budget and DEX size

## 1. Phone UI-hidden release (`app-memory-budget`)

- [ ] 1.1 Add `MapCanvasLifecycleTest.kt` cases for `uiHiddenReleasesPhoneRenderStorage`, `uiHiddenKeepsNativeTileCache`, `uiHiddenReleasesEvenWithCarSessionActive` and `resumeAfterUiHiddenRendersFreshFrame`, run them red on HEAD. (parent: `app-memory-budget` — Phone render storage is released when the UI is hidden)
- [ ] 1.2 Wire `ON_STOP` in `MapCanvasScreenContent.kt` to a ViewModel release method calling `MapRenderer.releaseRenderStorage()` and clearing `renderedBitmap`; keep the shared native tile-data cache untouched. (parent: `app-memory-budget` — Phone render storage is released when the UI is hidden)
- [ ] 1.3 Run `MapCanvasLifecycleTest` and the existing `MapCanvasViewModelCarSessionTest` and `MapRendererReleaseStorageTest`; all pass. (parent: `app-memory-budget` — Phone render storage is released when the UI is hidden)

## 2. Byte-bounded tile cache (`app-memory-budget`)

- [ ] 2.1 Add `TileCacheTest` cases for `byteBudgetEvictsLeastRecentlyUsed`, `byteBudgetShrinksWithHigherDpi`, `recentTileStillServedWithinByteBudget` and `retainedBytesAreReported`; run them red on HEAD. (parent: `app-memory-budget` — The rendered tile cache is bounded by bytes)
- [ ] 2.2 Add a byte budget (default 96 MiB) beside the tile count cap in `TileCache.kt`, evict LRU until both bounds hold, and expose `retainedBytes()`. (parent: `app-memory-budget` — The rendered tile cache is bounded by bytes)
- [ ] 2.3 Run `TileCacheTest` and `TileCacheRenderTest`; all pass, and a tile-budget diagnostics line carries numbers without coordinates. (parent: `app-memory-budget` — The rendered tile cache is bounded by bytes)

## 3. Play memory baseline (`app-memory-budget`)

- [ ] 3.1 Record Play Console Android vitals daily P90 anonymous RSS + swap and bitmap memory for phone and tablet, the documented thresholds with their source, and a device `dumpsys meminfo` baseline in `evidence/play-memory-baseline.md`; file an issue for any metric at or above its threshold. (parent: `app-memory-budget` — The Play memory baseline is measured and recorded; Case: none — device/Play Console measurement)
- [ ] 3.2 Update `guidelines/MapRendering.md` §2 with the UI-hidden release rule and the tile byte bound, and record the baseline recipe beside the evidence. (parent: `app-memory-budget`)

## 4. Release DEX gate (`release-dex-requirement`)

- [ ] 4.1 Add `buildSrc/src/test/kotlin/com/naviveylin/build/dex/DexSizeGateTest.kt` cases for `overThresholdIsRefused`, `eachFlavorIsMeasuredSeparately`, `underThresholdPassesWithByteCount` and `bundleWithoutDexIsAnError`; run them red first. (parent: `release-dex-requirement` — Release bundles refuse DEX above the Play threshold)
- [ ] 4.2 Add `DexSizeGate.kt` and `CheckReleaseDexSize.kt` in `buildSrc`, wire one task per release flavor into `app/build.gradle.kts` `release` after bundle assembly, and report measured bytes per flavor. (parent: `release-dex-requirement` — Release bundles refuse DEX above the Play threshold)
- [ ] 4.3 Run the buildSrc tests and a release build; record the measured DEX bytes for both AABs and confirm the release target fails when the threshold is mutated above the measured size. (parent: `release-dex-requirement` — Release bundles refuse DEX above the Play threshold)
- [ ] 4.4 Update `guidelines/Build.md` §5 and `.pi/skills/release-build/SKILL.md` with the DEX gate and the measured baseline count. (parent: `release-dex-requirement`)

## 5. Verification and falsification

- [ ] 5.1 Revert-check: mutate the tile-cache byte eviction condition and the DEX threshold comparison one at a time, confirm the named cases fail, restore, and run forced green (`-PforceTests --no-build-cache`). (parent: `app-memory-budget`, `release-dex-requirement`)
- [ ] 5.2 Run the changed unit suites and the affected module tests; confirm the release target compiles and the DEX check passes on both flavors. (parent: `app-memory-budget`, `release-dex-requirement`)
