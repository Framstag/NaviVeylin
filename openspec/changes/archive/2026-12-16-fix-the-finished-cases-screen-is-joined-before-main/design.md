# Design — fix-the-finished-cases-screen-is-joined-before-main

## Root cause

`auto/src/test/java/com/naviveylin/auto/host/MainDispatcherRule.kt:39` (`finished`) restores `Dispatchers.Main`
(`:49`) and stops nothing the case built. Every `MapScreen` a case constructs owns a scope that is process-lifetime
for its host (`MapScreen.kt:502`, `shutdownForTest` is the test-only seam over it), and `cancel()` marks its job
inactive immediately while a coroutine cancelled at a suspension point on `Dispatchers.Main` completes only when its
own resumption runs. A resumption that lands after `resetMain()` is
`IllegalStateException: Dispatchers.Main is used concurrently with setting it`, raised in the *next* case — which is
why the failure names `MapScreenTest`'s host-thread cases and not the case that leaked the work.

## The single fix

The rule that installs Main is the rule that must join:

1. `ScreenUnderTestRegistry.track(screen: MapScreen): MapScreen`
   (`auto/src/test/java/com/naviveylin/auto/host/ScreenUnderTest.kt:35`) records each screen the case builds. The
   signature names `MapScreen` and carries no type parameter: the generic `fun <T : MapScreen> track(screen: T): T`
   it replaces bought nothing — every caller passes and receives a `MapScreen` — and a type parameter used once in a
   parameter and once in the return is a declaration without a second user. This is the shape the item's recorded
   decision names.
2. `ScreenUnderTestRegistry.shutdownAll { drain }` cancels each tracked screen, re-runs `drain` until every scope is
   complete, and records how many did not stop within `MapScreen.shutdownForTest`'s bound
   (`screensThatOutlivedTheirTeardownForTest()`, `ScreenUnderTest.kt:59`).
3. `MainDispatcherRule.finished` calls `shutdownAll` with a drain that advances this rule's scheduler and idles
   Robolectric's paused main looper, and only then calls `resetMain()`.

## Alternatives the evidence eliminated

- **A `join()` on the case's own thread.** Eliminated: the thread that owns the case's `TestCoroutineScheduler` is
  the thread the cancelled coroutine needs to resume on, so a blocking join waits for work only it can run. The
  suite recorded that shape reddening at 1.082 s (`guidelines/BuildTests.md` §6b, the paragraph this delta adds the
  rule beside).
- **`runBlocking { join() }` around the drain**, as `awaitDaylightPush` does for the renderer. Eliminated by the
  same deadlock: it gives the drain no thread to run on.
- **`cancel()` without a wait.** Eliminated: `Job.isActive` is false the moment `cancel()` returns, so a guard built
  on it passes while the tail is still live — the state the exception is made of, and the reason the guard case
  asserts an uninterruptible tail's completion (`MapScreenTeardownTest.kt:122`, `:137`).
- **Shortening `MapScreen`'s scope in production.** Eliminated: the scope's lifetime is the production host's, and
  the red run names no production defect. The seam is a test hook (`:502`), not a behaviour change.
- **Per-class `@After` in the two red cases.** Eliminated: the race belongs to the rule both cases share, and it
  would leave the next case added to the class unprotected. `guidelines/BuildTests.md` §6b now states the rule for
  every teardown that restores Main.

## Blast radius

Two test sources and one production file gain a seam: `MainDispatcherRule.kt`, a new `ScreenUnderTest.kt`, a new
`MapScreenTeardownTest.kt`, `MapScreenTest.kt` (its nine constructions routed through one tracked helper) and
`MapScreen.kt` (`shutdownForTest` + `screenScopeForTest`). No production behaviour changes: both additions are
`internal` test hooks. The guideline section and its `tools/doc-routes.json` row carry the rule; the two `AGENTS.md` document-map rows that name §6b's lettered sections
restate their measured range as `0.9–4.1 kB per section (bytes/1000, one decimal)`, because the new paragraph grew
§6b past the `3.0 kB` bound those rows stated — `tools/check-doc-routes.sh` reads the row and exits 0 only with the
restatement, `tools/check-doc-values.sh` exits 0.

The three auto-module classes that install Main themselves — `PreferencesScreenTest.kt:53`,
`OverspeedDeltaPickerScreenTest.kt:56`, `VehicleAnchorPickerScreenTest.kt:58` — construct no `MapScreen`, so no
screen work of theirs can resume on Main after `resetMain()`. They keep today's behaviour and are not rewritten: the
guideline rule governs the next class that builds a screen, not a mass rewrite nobody measured.

## Rollback

Delete `ScreenUnderTest.kt` and `MapScreenTeardownTest.kt`, revert the four edited files and the `BuildTests.md` §6b
paragraph with its `doc-routes.json` row. Nothing else reads the registry.

## Verification

`./gradlew :auto:testDebugUnitTest --tests …MapScreenTeardownTest --tests …MapScreenTest -PforceTests -PjvmTestsOnly
--no-build-cache` — green (`evidence/green-restored.log`), and red with the teardown's join removed
(`evidence/red-mutation.log`), the file restored byte-for-byte (`cmp` clean).
