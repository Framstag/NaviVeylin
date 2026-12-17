# Proposal — fix-the-finished-cases-screen-is-joined-before-main

## Why

Item #1339, class `bug`. CI run 48935302570 reddened `:auto:testDebugUnitTest` with 1020 tests, 2 failed —
`MapScreenTest.theSurfaceDeliveryPushesNoNativeStylesheetFlagOnTheHostThread` and
`MapScreenTest.theTapPathDoesNotResolveTheNativeClientOnTheHostThread` — both carrying
`java.lang.IllegalStateException: Dispatchers.Main is used concurrently with setting it` at
`kotlinx.coroutines.test.internal.TestMainDispatcher$NonConcurrentlyModifiable.concurrentRW`.

**Root cause (one).** The rule that owns `Dispatchers.Main` in the auto module restored Main without stopping the
screen the finished case built: `auto/src/test/java/com/naviveylin/auto/host/MainDispatcherRule.kt:39`
(`finished`) calls `Dispatchers.resetMain()` (`:49`) and nothing else. A `MapScreen`'s scope is process-lifetime for
the host it was built for, and `cancel()` marks its job inactive at once — so work the finished case left suspended
on `Dispatchers.Main` resumes after the next case's `Dispatchers.setMain`, which is the exception above.

**Red case — the case the delta owns.** `MapScreenTeardownTest` is the guard this delta adds, and it is red on the
base's behaviour: with the teardown's join removed, case
`bTheFinishedCasesScreenIsStoppedBeforeMainIsRestored` fails with
`java.lang.AssertionError: the finished case's screen must be stopped before the next case installs Main`
(`evidence/red-mutation.log`, `evidence/red-teardown-join-removed.xml`: `tests="2" skipped="0" failures="1"
  errors="0"`, 2026-12-16T20:40:04.849Z).

**Green.** With the join in place the same class reports `tests="2" skipped="0" failures="0" errors="0"`
(`evidence/TEST-com.naviveylin.auto.map.MapScreenTeardownTest.xml`, 2026-12-16T20:41:42.448Z) and the class the CI
run reddened reports `tests="9" skipped="0" failures="0" errors="0"`
(`evidence/TEST-com.naviveylin.auto.map.MapScreenTest.xml`, 2026-12-16T20:41:53.961Z).

**Owning requirement.** `unit-test-suite-runtime` — this delta adds the requirement *A finished case's screen is
joined before Main is restored*, the requirement the changed sources cite.

**Owning guideline section.** `guidelines/BuildTests.md` §6b "Teardown, the Compose sandbox and geometry claims" —
the section that already owns "teardown — release what the test starts" and the `Job.isActive` shorthand this rule
corrects.

LOOP-ROUTE: guidelines/BuildTests.md §6b

**Surface, counted before the plan was fixed** (`tools/look.sh 'Dispatchers.resetMain'`, and
`tools/look.sh 'MapScreen\('` over `auto/src/test`): one shared rule to change
(`auto/src/test/java/com/naviveylin/auto/host/MainDispatcherRule.kt:49`), one screen-side hook
(`auto/src/main/java/com/naviveylin/auto/map/MapScreen.kt:502`), one registry and one guard class with two cases
added, the nine `MapScreen(...)` constructions of `MapScreenTest` rerouted through one helper
(`auto/src/test/java/com/naviveylin/auto/map/MapScreenTest.kt:589`), no case rewritten, no fixture realigned. The
three siblings that manage Main themselves — `PreferencesScreenTest.kt:53`, `OverspeedDeltaPickerScreenTest.kt:56`,
`VehicleAnchorPickerScreenTest.kt:58` — build no `MapScreen` and keep today's behaviour; the guideline rule states
the requirement for the next class that does.

## What changes

`MainDispatcherRule.finished` stops the screens the case built through a new `ScreenUnderTestRegistry` and waits,
re-running the caller's drain (the case's test scheduler and Robolectric's paused main looper) until each scope is
complete, within a declared bound — **before** `resetMain()`. `MapScreen` gains the test-only seam
`shutdownForTest` (`:502`), and `MapScreenTest` routes its nine constructions through one tracked helper.
