# app-memory-budget Specification

## Purpose

The application keeps its on-device memory inside the budget Google Play's product requirements name: the rendered tile cache, the native caches and the release build's own footprint are bounded and measured, so a change that grows them is refused by a check rather than discovered by a device.

## Requirements

### Requirement: Phone render storage is released when the UI is hidden

When the phone UI is hidden, the phone map SHALL release its bitmap tile cache, frame buffers,
emitted frame and pooled idle render targets; the shared native tile-data cache SHALL remain
untouched so a car surface can keep rendering from it. The next visible frame SHALL render fresh.

#### Scenario: UI hidden releases phone render storage
- **WHEN** the phone map has rendered a frame and the UI becomes hidden
- **THEN** the phone tile cache, frame buffers, emitted frame and pooled idle targets are released
- **Case**: MapCanvasLifecycleTest#uiHiddenReleasesPhoneRenderStorage

#### Scenario: Shared native cache survives UI hidden
- **WHEN** the phone map UI becomes hidden
- **THEN** the configured native tile-data cache capacity is not lowered or cleared
- **Case**: MapCanvasLifecycleTest#uiHiddenKeepsNativeTileCache

#### Scenario: UI hidden releases while a car session is active
- **WHEN** a car session is active and the phone map UI becomes hidden
- **THEN** the phone-owned render storage is released and the car surface keeps rendering
- **Case**: MapCanvasLifecycleTest#uiHiddenReleasesEvenWithCarSessionActive

#### Scenario: Returning to the UI renders fresh
- **WHEN** the phone UI becomes visible after its render storage was released
- **THEN** the next map frame renders from scratch and is displayed
- **Case**: MapCanvasLifecycleTest#resumeAfterUiHiddenRendersFreshFrame

### Requirement: The rendered tile cache is bounded by bytes

The tile cache SHALL bound the bytes its retained bitmaps occupy, in addition to its tile count
maximum, evicting least-recently-used tiles until both bounds hold. The byte bound SHALL scale
with tile pixel area so a higher render DPI retains fewer tiles.

#### Scenario: Byte budget evicts the least recently used tile
- **WHEN** storing a tile would exceed the byte budget
- **THEN** least-recently-used tile bitmaps are evicted until the retained bytes are within budget
- **Case**: TileCacheTest#byteBudgetEvictsLeastRecentlyUsed

#### Scenario: Higher DPI retains fewer tiles under the same budget
- **WHEN** tiles are rendered at a higher DPI with four times the tile pixel area
- **THEN** the maximum number of retained tiles for the same byte budget is one quarter
- **Case**: TileCacheTest#byteBudgetShrinksWithHigherDpi

#### Scenario: A recent tile inside the byte budget is still served
- **WHEN** a tile was stored and the cache remains inside its byte budget
- **THEN** a lookup with the same key and epoch returns that tile
- **Case**: TileCacheTest#recentTileStillServedWithinByteBudget

#### Scenario: Retained bytes are reported for diagnostics
- **WHEN** the tile cache holds tiles
- **THEN** it exposes the current retained bitmap byte count for the diagnostics line
- **Case**: TileCacheTest#retainedBytesAreReported

### Requirement: The Play memory baseline is measured and recorded

Before the 2027-02-15 deadline the owner SHALL record the Play Console Android vitals daily P90
anonymous RSS + swap and bitmap memory for mobile and tablet devices, the documented threshold
values, and an on-device `dumpsys meminfo` baseline in `evidence/play-memory-baseline.md`.

#### Scenario: Vitals P90 and thresholds are recorded
- **WHEN** the baseline is taken
- **THEN** the file records the P90 anonymous RSS + swap, bitmap memory, measured date, form factor and the documented thresholds with their source
- **Case**: none — Play Console Android vitals and device `dumpsys` are measurements, recorded in evidence/play-memory-baseline.md

#### Scenario: A metric over its threshold is filed
- **WHEN** a recorded metric is at or above its documented threshold
- **THEN** an issue naming the metric, value and threshold is filed
- **Case**: none — the threshold comparison is a review of the recorded baseline file
