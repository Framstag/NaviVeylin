# Proposal — Play Product Requirements: memory budget and DEX size

## Why

Google Play's 2026 Developer Update adds two product requirements enforced from 2027-02-15:
apps must keep P90 anonymous RSS + swap and bitmap memory below the documented thresholds on
mobile and tablet devices, and apps whose DEX exceeds 10 MB must reach at least 25 % coverage
across optimization, shrinking and obfuscation. Non-compliance can reduce visibility, limit
updates or pause new installs.

The current application already trims the native tile-data cache under memory pressure and
already runs R8 with resource shrinking on release builds, whose DEX is ~3.88 MiB and therefore
currently exempt from the DEX requirement. Two gaps remain: the phone UI-hidden path releases
only the native tile-data cache and keeps the render bitmaps (tile cache, frame buffers, emitted
frame and pooled targets), and the tile cache is capped at 200 tiles regardless of DPI, which at
420 dpi allows ~5 MB per tile and up to ~1 GB of bitmap memory. There is also no recorded P90
baseline and no gate that notices when release DEX approaches 10 MB.

## What Changes

- **Phone UI-hidden release.** When the phone UI is hidden, the phone map releases its own render
  storage through `MapRenderer.releaseRenderStorage()`; the shared native tile-data cache stays
  untouched so a live car session keeps rendering.
- **Byte-bounded tile cache.** `TileCache` gains a byte budget beside its tile count cap and
  evicts least-recently-used tiles until both bounds hold; retained bytes are exposed for
  diagnostics.
- **Play memory baseline.** The owner records Play Console Android vitals P90 anonymous RSS +
  swap and bitmap memory for phone and tablet plus the documented threshold values, and an
  on-device `dumpsys meminfo` baseline, in `evidence/play-memory-baseline.md`.
- **Release DEX gate.** A buildSrc check wired into the `release` target measures the total
  `*.dex` bytes in each release AAB (mobile and automotive) and refuses > 10,000,000 bytes.
- **No new sensor row.** `package-size` measures total debug APK bytes against a growth baseline;
  release AABs are not published by CI, so the release target owns the DEX check.

Additive: no native/JNI change, no persisted data change, no submodule patch. Rollback is the
revert of the change; release AABs already pass the DEX bound, and releasing render storage only
costs a fresh render on the next visible frame.

## Capabilities

### New Capabilities

- `app-memory-budget`: phone-owned render storage is released when the UI is hidden, the rendered
  tile cache is bounded by bytes as well as tile count, and the Play memory baseline is recorded.
- `release-dex-requirement`: the release target measures packaged DEX bytes per flavor and refuses
  a bundle above the Play 10 MB threshold.

### Modified Capabilities

- None.

## Impact

- `app/src/main/java/com/naviveylin/platform/map/TileCache.kt` — byte budget and retained-byte
  accessor.
- `app/src/main/java/com/naviveylin/platform/map/MapCanvasScreenContent.kt` — lifecycle observer
  releases phone render storage on UI hidden via a ViewModel method.
- `app/src/main/java/com/naviveylin/platform/map/MapCanvasViewModelCamera.kt` — phone release
  entry point reused outside the car-session edge.
- `app/src/test/java/com/naviveylin/platform/map/TileCacheTest.kt` — byte-budget cases.
- new `app/src/test/java/com/naviveylin/platform/map/MapCanvasLifecycleTest.kt` — UI-hidden cases.
- `app/build.gradle.kts` — release target depends on the DEX check tasks.
- new `buildSrc/src/main/kotlin/com/naviveylin/build/dex/DexSizeGate.kt` and
  `CheckReleaseDexSize.kt` — packaged DEX measurement; tests in `DexSizeGateTest.kt`.
- `guidelines/MapRendering.md` §2 (bitmap lifecycle) and `guidelines/Build.md` §3/§5 (release
  commands and versioning) record the new bounds; `.pi/skills/release-build/SKILL.md` names the
  DEX gate.
- No manifest component, dependency, native/JNI change or submodule patch.

LOOP-ROUTE: guidelines/MapRendering.md §2
LOOP-ROUTE: guidelines/Build.md §5

surface: 2 capability deltas created and 0 modified — 4 requirement bodies added, 15 scenarios added; 2 app source files, 1 build-file, 1 buildSrc class, 1 guideline, 1 skill; `git diff --stat HEAD -- app buildSrc guidelines .pi/skills`

## Reopened 2026-12-26

This change was archived on 2026-12-23 with **11 of 14 tasks done**, and it archived its spec deltas: all four
requirements of `specs/release-dex-requirement/spec.md` and `specs/app-memory-budget/spec.md` are in the shipped
specs of those capabilities. Two children (#1643, #1644) were excluded from the loop as `agent/excluded-settled` on
the strength of that archive; they are eligible again (`cleanup-todo`, 2026-12-26).

**No spec delta is carried.** The deltas landed at archive time, so carrying them again would add every requirement
a second time on the next archive. The remaining work is the tasks in `tasks.md`.
