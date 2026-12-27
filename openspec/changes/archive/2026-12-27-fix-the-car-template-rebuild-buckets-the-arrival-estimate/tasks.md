# Tasks — the car template rebuild buckets the arrival estimate

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/BuildNative.md` §10f for the check that owns the rate.

## 1. The red case, before the fix

- [x] 1.1 `auto/src/test/java/com/naviveylin/auto/navigation/NavigationTemplateMapperTest.kt` — add
      `hasStateChanged_ignoresASubMinuteArrivalEstimateChange` (two states differing only inside the displayed
      minute) and `hasStateChanged_detectsAnArrivalEstimateChangeAcrossTheDisplayedMinute`.
      Verify: `./gradlew :auto:testDebugUnitTest --tests "com.naviveylin.auto.navigation.NavigationTemplateMapperTest"`
      fails on the base with the ignore-case red — `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`
      (`tests="1" failures="1"`, 2026-12-27T01:22:16.471Z).

## 2. The fix and its proof

- [x] 2.1 `auto/src/main/java/com/naviveylin/auto/navigation/NavigationTemplateMapper.kt` — `hasStateChanged`
      compares `etaMillis / 60_000` and its KDoc states the displayed minute and the measurement behind it.
      Verify: the same run passes both new cases —
      `evidence/after-change.log`, `evidence/after-change.xml` (`tests="2" failures="0"`, 2026-12-27T01:22:33.529Z).

## 3. The rule text and the delta

- [x] 3.1 `guidelines/BuildNative.md` §10f — the template-rate check records that the residual rate follows
      the displayed minute, not the estimate's update rate; route `guidelines/BuildNative.md` §10f.
      Verify: `tools/check-doc-routes.sh` and `tools/check-rule-routes.sh` pass.
- [x] 3.2 `openspec/specs/car-host-fault-isolation/spec.md` — the modified requirement and its two scenarios
      name the new case ids. The requirement id is already classified in `tools/feature-list/specs.json`, so
      no new classification row is introduced.
      Verify: `openspec change validate fix-the-car-template-rebuild-buckets-the-arrival-estimate` and
      `tools/gen-feature-list.sh --check-classification` report no new unclassified id.

## 4. Evidence and completion before the gate

- [x] 4.1 Copy the red/green XMLs and logs and the car-AVD captures into `evidence/`.
      Verify: `bash tools/loop/evidence-check.sh fix-the-car-template-rebuild-buckets-the-arrival-estimate --root .`
      reports no FAIL.
