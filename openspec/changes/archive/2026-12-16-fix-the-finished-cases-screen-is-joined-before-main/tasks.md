# Tasks — fix-the-finished-cases-screen-is-joined-before-main

- [x] 1.1 Red asserted on the base's behaviour: remove the `ScreenUnderTestRegistry.shutdownAll { … }` call from
      `MainDispatcherRule.finished` and run
      `./gradlew :auto:testDebugUnitTest --tests 'com.naviveylin.auto.map.MapScreenTeardownTest' -PforceTests
      -PjvmTestsOnly --no-build-cache`; verify the build fails with
      `java.lang.AssertionError: the finished case's screen must be stopped before the next case installs Main`, and
      keep `evidence/red-mutation.log` with `evidence/red-teardown-join-removed.xml`
      (`tests="2" skipped="0" failures="1" errors="0"`).
- [x] 1.2 Restore the file byte for byte from the copy taken before the mutation: `cmp` reports the two identical,
      and `git diff --stat` on `MainDispatcherRule.kt` still counts the change's own 15 insertions.
- [x] 1.3 Add the screen-side seam in `auto/src/main/java/com/naviveylin/auto/map/MapScreen.kt`: `shutdownForTest`
      (`:502`), which cancels the scope, re-runs the caller's drain until the scope is complete within a declared
      bound, and answers whether it stopped, plus the read-only `screenScopeForTest` the guard asserts on.
- [x] 1.4 Add `auto/src/test/java/com/naviveylin/auto/host/ScreenUnderTest.kt`: `track` (`:35`) and `shutdownAll`,
      the latter reporting through `screensThatOutlivedTheirTeardownForTest()` (`:59`). `track`'s signature names
      `MapScreen` and carries no type parameter — the item's recorded decision; verified by the focused run
      compiling every call site.
- [x] 1.5 Change `MainDispatcherRule.finished` to stop and join the case's screens **before** `resetMain()`, with a
      drain that advances the rule's scheduler and idles Robolectric's paused main looper (`Looper`,
      `Shadows.shadowOf`).
- [x] 1.6 Add the guard class `auto/src/test/java/com/naviveylin/auto/map/MapScreenTeardownTest.kt`: the first case
      leaves a real thread dispatching on `Dispatchers.Main` and an uninterruptible tail (`:122`), the second
      (`:128`) asserts the scope is inactive, the tail completed (`:137`), the registry reports nothing outlived the
      teardown, and Main is usable again.
- [x] 1.7 Route `MapScreenTest`'s nine `MapScreen(...)` constructions through one tracked helper
      (`auto/src/test/java/com/naviveylin/auto/map/MapScreenTest.kt:589`), so the class the CI run reddened is under
      the same join.
- [x] 1.8 Green focused run after the restore:
      `./gradlew :auto:testDebugUnitTest --tests 'com.naviveylin.auto.map.MapScreenTeardownTest'
      --tests 'com.naviveylin.auto.map.MapScreenTest' -PforceTests -PjvmTestsOnly --no-build-cache` — `BUILD
      SUCCESSFUL`; the two XMLs are `evidence/TEST-com.naviveylin.auto.map.MapScreenTeardownTest.xml`
      (`tests="2" skipped="0" failures="0" errors="0"`) and
      `evidence/TEST-com.naviveylin.auto.map.MapScreenTest.xml`
      (`tests="9" skipped="0" failures="0" errors="0"`), and `evidence/green-restored.log` is the run's own output.
- [x] 1.9 State the rule where it belongs: the `BuildTests.md` §6b paragraph "a teardown that restores
      `Dispatchers.Main` joins what it cancelled", its `tools/doc-routes.json` row, and the two `AGENTS.md`
      document-map rows that name §6b's lettered sections, restated to the measurement the new paragraph produces
      (`0.9–4.1 kB per section`); verify `tools/check-doc-routes.sh` and `tools/check-doc-values.sh` both exit 0.
- [x] 1.10 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-finished-cases-screen-is-joined-before-main
      --root .` reports nothing, then archive with `openspec archive --yes` so the delta merges into
      `openspec/specs/unit-test-suite-runtime/spec.md`. `unit-test-suite-runtime` is already classified in
      `tools/feature-list/specs.json` (`:198`), so this change adds no row there.
- [ ] 1.11 The project gate `./tools/loop/gate.sh`, once, on the archived tree.
