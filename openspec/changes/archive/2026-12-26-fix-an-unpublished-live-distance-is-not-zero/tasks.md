# Tasks — fix-an-unpublished-live-distance-is-not-zero

Spec: `next-turn-overlay` (added requirement "An unpublished live distance is not a fabricated zero").

## 1. Red case

- [x] 1.1 `core/src/test/java/com/naviveylin/core/guidance/RemainingMetersTest.kt` — the case set: a published
  distance is shown as published, an absent distance and a `NaN` distance each fall back to the step's own leg
  distance, and a known `0.0` stays `0.0`. Verified on HEAD
  (`fe36d1ff0e30574df6fda7504ff9e7a08970fe9f`) with
  `./gradlew :core:testDebugUnitTest --tests "com.naviveylin.core.guidance.RemainingMetersTest" -PforceTests --no-build-cache -x :architecture:test`
  → `4 tests completed, 2 failed`, `java.lang.AssertionError: expected:<40.0> but was:<0.0>` and
  `expected:<40.0> but was:<NaN>`; XML `evidence/red-on-head.xml`: `tests="4" skipped="0" failures="2"
  errors="0" timestamp="2026-12-26T21:35:05.678Z"`.

## 2. The fix

- [x] 2.1 `core/src/main/java/com/naviveylin/core/guidance/ManoeuvreTurnTypes.kt` — `remainingMeters` returns
  `remainingDistance?.takeIf { !it.isNaN() } ?: legDistance` and its doc comment states the fallback. Verified:
  the whole case set is green — XML `evidence/green-after-fix.xml`: `tests="4" skipped="0" failures="0"
  errors="0" timestamp="2026-12-26T21:35:23.161Z"` — and `git diff` shows no call site changed.
- [x] 2.2 Revert-check (one mutation, the reported one): restored `?: 0.0`; the absent and `NaN` cases fail
  with `expected:<40.0> but was:<0.0>` and `expected:<40.0> but was:<NaN>` — XML `evidence/revert-red.xml`:
  `tests="4" skipped="0" failures="2" errors="0" timestamp="2026-12-26T21:35:34.819Z"` — then restored the
  fix and re-ran green — XML `evidence/revert-restored.xml`: `tests="4" skipped="0" failures="0" errors="0"
  timestamp="2026-12-26T21:35:45.158Z"`.

## 3. Evidence and close

- [x] 3.1 Copied `evidence/red-on-head.xml`, `evidence/green-after-fix.xml`, `evidence/revert-red.xml` and
  `evidence/revert-restored.xml` (with their logs) into the change's `evidence/` and into the item's
  evidence directory, and ran
  `bash tools/loop/evidence-check.sh openspec/changes/fix-an-unpublished-live-distance-is-not-zero --root .`
  → `evidence-check: PASS` (C1 1 checked, C2 7 pairs confirmed, C4 no mutation marker owed, C5 208
  `file:line` resolved, C6 1 route line resolved).
- [x] 3.2 `bash tools/gen-feature-list.sh --check-classification` → `classified: 197, unclassified: 0,
  pending: 0` (`next-turn-overlay` already carries its `routing` row), then
  `openspec archive fix-an-unpublished-live-distance-is-not-zero --yes` → archived as
  `2026-12-26-fix-an-unpublished-live-distance-is-not-zero`, `next-turn-overlay: + 1 added`.
