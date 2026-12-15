# Tasks — the manual-check case owns its maps root

## 1. Red: the fixture's isolation, asserted

- [x] 1.1 Add `theProcessStartCheckDoesNotShareThisClassesMapsRoot` to
  `app/src/test/java/com/naviveylin/data/MapUpdatesTest.kt`: assert the application under the class is not
  `NaviVeylinApp`, the writer that sweeps `filesDir/maps`. Verify: `./gradlew :app:testMobileDebugUnitTest
  --tests 'com.naviveylin.data.MapUpdatesTest'` failed on that case and only that case —
  `tests="18" failures="1"`, timestamp `2026-12-15T09:18:53Z`, message `no process-start check may sweep the
  maps root this class writes` — and the XML is `evidence/red-mapupdates-before-config.xml`.
- [x] 1.2 Ask the gate for its plan (`./tools/loop/gate.sh --plan --base
  7de91a1980ada298eba51ffc54c29491d4187f2c`) and read its first line: `./gradlew test -PforceTests
  -PjvmTestsOnly --no-build-cache`, the whole suite, not the cheap declaration check this step exists for. This
  delta writes no `# files:`-style declaration to narrow: the app unit suite's row in
  `tools/case-harnesses.json:141-150` is `kind: classes`, so its names are read from the test methods in
  `app/src/test` and a new case cannot be refused by a declaration. The declaration check that does exist for
  `**Case**:` lines was run instead and is green: `bash tools/check-case-names.sh` →
  `CASE-NAMES: ok harnesses=43 lines=1826 named=1629 none=103 unnamed=94 unclaimed=6259`. Verify: the check's own
  output is `evidence/case-names.log`, written from this tree; the plan's first line is quoted above as the gate
  printed it and no log of that call was retained.

## 2. Green: the class runs without the process-start check

- [x] 2.1 Add `@Config(application = Application::class)` to `MapUpdatesTest` with the imports it needs
  (`android.app.Application`, `org.robolectric.annotation.Config`), and a comment naming the race it removes.
  Verify: `./gradlew :app:testMobileDebugUnitTest --tests 'com.naviveylin.data.MapUpdatesTest'` is green —
  `tests="18" failures="0" errors="0"`, timestamp `2026-12-15T09:19:24Z` —
  `evidence/green-mapupdates-after-config.xml`.
- [x] 2.2 Strengthen `aManualCheckLeavesStagingDataAlone`: write a partial file into `.<name>.incoming` before
  `checkNow()` and assert after it that the directory **and** the bytes are unchanged. Verify: the case is green
  in the same run as 2.1, and its two assertions are the ones the delta's scenario states (`assertTrue` on the
  directory, `assertEquals` on the bytes).

## 3. Evidence and completion

- [x] 3.1 Copy the red run's and the green run's JUnit XML for `MapUpdatesTest` into this change's `evidence/`
  and into the item's evidence directory. Verify: `bash tools/loop/evidence-check.sh
  openspec/changes/archive/2026-12-15-fix-the-manual-check-case-owns-its-maps-root --root .` → `evidence-check:
  PASS` (C1 references 2/2, C5 223 pointers resolved, C6 route present).
- [x] 3.2 Classify this change's own delta in `tools/feature-list/specs.json` — one row per unnamed id under
  `specs/`. Verify: the delta's only id is the capability `map-updates`, already named at
  `tools/feature-list/specs.json:122` (`area: offline-maps`, `userVisible: true`, `surfaces: ["phone"]`), so no
  row is owed and nothing was added.
- [x] 3.3 Run the project's gate once from the change root and quote its `LOOP-GATE:` line. Verify:
  `./tools/loop/gate.sh` writes the tally into the item's `gate.log`.
