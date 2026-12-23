# Design — Play Product Requirements: memory budget and DEX size

Motivation and scope: see `proposal.md`. Requirement-level behaviour: see
`specs/app-memory-budget/spec.md` and `specs/release-dex-requirement/spec.md`.

## Context

- `MemoryPressureResponder` reacts to `TRIM_MEMORY_UI_HIDDEN`/`BACKGROUND` and the 30 s low-memory
  poll by trimming `NativeTileDataCache` only; it holds no phone renderer reference.
- `MapRenderer.releaseRenderStorage()` already recycles the frame buffers, drops the tile cache and
  emitted frame, clears pooled idle targets and keeps the native tile-data cache; it is called only
  from `suspendPhoneMap()` on a car-session rising edge.
- `TileCache` uses `DEFAULT_MAX_SIZE = 200` tiles; tile pixels are `256 * densityDpi / 96`, so at
  420 dpi one ARGB_8888 tile is ~5.0 MB.
- Release AABs produced locally have a single `base/dex/classes.dex` of 4,072,676 bytes (~3.88 MiB);
  the debug APK carries ~65 MB of unminified DEX. CI publishes only the debug APK; release AABs are
  local (`tools/build-inputs.sh`).
- `package-size` sensor reads the debug APK total size against a 1.1× baseline; it cannot observe
  release DEX bytes or the absolute 10 MB bound.

## Goals / Non-Goals

Goals: release phone render bitmaps on UI hidden; bound tile-cache bitmap bytes; record the Play
P90 memory baseline with thresholds; refuse release bundles whose DEX exceeds 10 MB.

Non-goals: no native/JNI or submodule change; no new sensor row; no R8 rule redesign (current
bundles are below the threshold and already minified); no Play Console API integration.

## Decisions

### D1 — UI-hidden release is driven by the phone lifecycle, not the memory responder

The phone lifecycle observer (`MapCanvasScreenContent.kt`, `ON_STOP`) calls a ViewModel method
that invokes `MapRenderer.releaseRenderStorage()` and drops `renderedBitmap` from UI state.
Alternatives: (a) have `MemoryPressureResponder` own the release — rejected because the responder
is process-scoped and has no phone renderer reference, and adding one couples process memory policy
to a UI object; (b) release only inside `onTrimMemory` — rejected because `TRIM_MEMORY_UI_HIDDEN`
is a hint the platform may skip, while `ON_STOP` is the lifecycle edge that matches "UI hidden".
Threading: the callback runs on the main thread; `releaseRenderStorage` takes the renderer's
internal buffer lock, bumps the epoch and performs no native call, so it is safe from a lifecycle
callback. The native tile-data cache is untouched.

### D2 — Tile cache gets a byte budget beside the tile count cap

`TileCache` accepts a maximum retained byte count (default 96 MiB) and, after each put, evicts
least-recently-used entries until both `size <= maxSize` and `retainedBytes <= maxBytes`; it exposes
`retainedBytes()` for diagnostics. Alternatives: (a) lower the tile count to 64 — rejected because
the byte cost per tile varies fourfold across DPI and a count alone still permits hundreds of MB;
(b) shrink tiles to a fixed pixel size independent of DPI — rejected because it changes rendered
label quality and tile composition, which is a separate rendering change. Threading: same
synchronized methods as today; the eviction walk is O(n) on put only.

### D3 — Release DEX gate lives in buildSrc and is wired into the release target

A buildSrc gate class reads each AAB as a zip, sums the uncompressed sizes of entries ending in
`.dex`, compares with a 10,000,000-byte constant, and a Gradle task per flavor (`checkDexSizeMobileRelease`,
`checkDexSizeAutomotiveRelease`) runs after bundle assembly and is a dependency of `release`.
Alternatives: (a) add a `dex-size` sensor row — rejected because CI does not produce release AABs
and `tools/build-inputs.sh --check` refuses an input no pipeline publishes; (b) script the check
only in `.pi/skills/release-build` — rejected because `./gradlew release` alone would bypass it.
Threading: Gradle task reads files on the build worker; no concurrency added. The gate reports
bytes per flavor and fails with a message pointing at the Play 10 MB rule.

### D4 — Play memory baseline is a recorded evidence file, not a sensor

The owner reads Play Console Android vitals P90 anonymous RSS + swap and bitmap memory for phone
and tablet, records the documented threshold values with their source, and captures `dumpsys
meminfo` on a device in `evidence/play-memory-baseline.md`; any value at or above threshold is filed
as an issue. Alternatives: (a) infer thresholds from local emulator runs — rejected because
Android vitals P90 is measured across the device population and the documented thresholds are the
contract; (b) add a runtime memory sensor — rejected because the Play metric is anonymous RSS +
swap and bitmap memory from the Play aggregate, not a single-process sample.

## Risks / Trade-offs

- Releasing phone render storage on every background/foreground switch costs one fresh render on
  return; accepted, and a navigation session keeps its state in the shared engine.
- A 96 MiB tile budget may evict tiles during fast panning at high DPI; the next frame may
  re-render more tiles. The bound is a constant and can be tuned after the baseline measurement.
- The DEX gate fails the release on a future dependency bump; that is intentional and points the
  author at R8, but it can block release until fixed.
- `ON_STOP` fires on configuration changes/rotation; the renderer's epoch bump drops in-flight
  renders and the next visible frame re-renders, which is the existing release path's contract.

## Migration Plan

No persisted data or native state migrates. The tile cache budget and DEX gate apply on first run
of the change; a rollback reverts the code and build-file changes and leaves data untouched.

## Verification

- Unit tests: `TileCacheTest` byte-budget cases; `MapCanvasLifecycleTest` UI-hidden cases;
  `DexSizeGateTest` for both flavors, threshold, pass and missing-DEX cases.
- Revert-check: mutate the byte eviction condition and the DEX threshold comparison, confirm the
  named cases fail, restore, forced green run.
- Build: compile and run the changed test classes through `run-tests`; run the release build's
  DEX check on both AABs and record the measured bytes.
- Device: owner records Play Console Android vitals P90 and `dumpsys meminfo` baseline in
  `evidence/play-memory-baseline.md`; no coordinate is logged.

## Open decisions

none
