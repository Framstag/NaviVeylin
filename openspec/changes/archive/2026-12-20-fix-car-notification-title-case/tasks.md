# Tasks: fix-car-notification-title-case

## 1. The red case on the base

- [x] 1.1 Confirm `app: NavigationNotificationBuilderTest` "carContentUsesCarTextRolesAndManeuverIcon" fails on the
      base with `expected:<[Turn left]> but was:<[Hauptstrasse]>`.
      Verify: `evidence/red-on-HEAD.xml` tests=1 failures=1 (2026-12-20T11:38:48.176Z).

## 2. The stale assertion

- [x] 2.1 `app/src/test/java/com/naviveylin/service/NavigationNotificationBuilderTest.kt:83` — assert the compact
      cue `Hauptstrasse` the car hint now titles with, instead of the retired phone short wording `Turn left`.
      Verify: focused `:app:testMobileDebugUnitTest --tests "com.naviveylin.service.NavigationNotificationBuilderTest.carContentUsesCarTextRolesAndManeuverIcon"`
      passes, with its XML copied to `evidence/after-change.xml`.

## 3. Documents and evidence

- [x] 3.1 Add the `auto-navigation-hints` — "Car hint content" scenario naming the builder case, and record the
      `LOOP-ROUTE: guidelines/DesignCrossVariant.md §8a` line (the rule already exists there; no guideline edit owed).
- [x] 3.2 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-car-notification-title-case --root .` and
      `openspec validate fix-car-notification-title-case --strict`.
- [x] 3.3 Classify the delta in `tools/feature-list/specs.json` if it introduces an unnamed capability id, archive
      the change with `openspec archive --yes`, and run the gate once.
