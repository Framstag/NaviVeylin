# Tasks — the update check states a readable failure reason

## 1. Red: the failure banner asserts localized reasons

- [x] 1.1 Add `aCheckFailureStatesEachRepositoryFailuresLocalizedReason` and
  `anUnmappedCheckFailureFallsBackToTheGenericMessage` to
  `app/src/test/java/com/naviveylin/platform/mapmanager/MapUpdatesSectionTest.kt`, asserting each mapped
  `RepositoryFailure` renders its localized sentence and the fallback renders the generic message, never the
  class simple name. Verify: `./gradlew :app:testMobileDebugUnitTest --tests
  'com.naviveylin.platform.mapmanager.MapUpdatesSectionTest'` failed on those two cases —
  `tests="9" failures="2" errors="0"`, timestamp `2026-12-29T11:07:47.915Z` —
  `evidence/red-mapupdatessection-before.xml`.
- [x] 1.2 Ask the gate for its plan (`./tools/loop/gate.sh --plan --base
  12bee1418f069d0535a6843db1dbde9111e9ada3`) and read its first line: `bash tools/check-gate-coverage.sh`,
  followed by the full unit suite and the mobile debug assemble. The app unit suite rows are `kind: classes`,
  so the new cases are collected from the test methods and no `# files:` declaration is narrowed; the plan
  named no case-declaration check for this delta.

## 2. Green: every repository failure states its localized reason

- [x] 2.1 Add the five reason strings (`updates_check_failed_reason_unencrypted`,
  `updates_check_failed_reason_malformed_url`, `updates_check_failed_reason_http_status`,
  `updates_check_failed_reason_unreachable`, `updates_check_failed_reason_unsupported_schema`) to both
  `app/src/main/res/values/strings.xml` and `app/src/main/res/values-de/strings.xml`.
- [x] 2.2 Replace `it.javaClass.simpleName` in `MapUpdatesSection.kt:107` with the
  `RepositoryFailure.checkFailureReason()` mapper (`MapUpdatesSection.kt:136`) and fall back to
  `updates_check_failed_unknown` for unmapped cases. Verify: the focused run is green —
  `tests="9" failures="0" errors="0"`, timestamp `2026-12-29T11:08:55.049Z` —
  `evidence/green-mapupdatessection-after.xml`.

## 3. Evidence and completion

- [x] 3.1 Copy the red and green JUnit XMLs into this change's `evidence/` and into the item's evidence
  directory. Verify: `bash tools/loop/evidence-check.sh
  openspec/changes/fix-the-update-check-states-a-readable-reason --root .` → `evidence-check: PASS`.
- [x] 3.2 Classify this change's own delta in `tools/feature-list/specs.json` — the delta's only capability
  id is `map-updates`, already named at `tools/feature-list/specs.json:807` (`area: offline-maps`,
  `userVisible: true`, `surfaces: ["phone"]`), so no row is owed and nothing was added.
- [x] 3.3 Archive the change with the merged delta (`openspec archive --yes`) before running the gate.
- [x] 3.4 Run the project's gate once from the change root and quote its `LOOP-GATE:` line. Verify:
  `./tools/loop/gate.sh` writes the tally into the item's `gate.log`.
