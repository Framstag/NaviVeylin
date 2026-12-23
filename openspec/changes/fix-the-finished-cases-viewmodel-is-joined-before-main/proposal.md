# Proposal — fix-the-finished-cases-viewmodel-is-joined-before-main

## Why

Item #1443, class `bug`. `Build debug APK (all ABIs)` on PR #1440 (`063080d2c`) failed twice, both times in the
same two cases and both times from the teardown:

```
MapCanvasViewModelFreeDrivingStatusTest > labelShowsPublishedRoad FAILED
MapCanvasViewModelFreeDrivingStatusTest > publishesRoadAndSpeedOnFix FAILED
    java.lang.IllegalStateException: Dispatchers.Main is used concurrently with setting it
        at kotlinx.coroutines.test.internal.TestMainDispatcher$NonConcurrentlyModifiable.setValue(TestMainDispatcher.kt:85)
        at kotlinx.coroutines.test.TestDispatchers.resetMain(TestDispatchers.kt:34)
        at com.naviveylin.test.MainDispatcherRule.finished(MainDispatcherRule.kt:42)
```

**Root cause (one).** `MainDispatcherRule.finished`
(`app/src/test/java/com/naviveylin/test/MainDispatcherRule.kt:40-42`) reset Main without stopping the
`MapCanvasViewModel` the finished case built: `wireFixQuality`
(`app/src/main/java/com/naviveylin/platform/map/MapCanvasViewModelFollowWiring.kt:88`) runs
`viewModelScope.launch(Dispatchers.Default)` on the real thread pool, `cancelScopeForTest()`
(`MapCanvasViewModelCamera.kt:371`) only cancels and joins nothing, so a real thread can still dispatch through
`Dispatchers.Main` while the next case calls `Dispatchers.setMain`.

**Red case — the case the delta owns.** `MapCanvasViewModelTeardownTest` is the guard this delta adds, and it is
red on the base's behaviour: with the rule's ViewModel join absent, case
`bTheFinishedCasesViewModelIsStoppedBeforeMainIsRestored` fails with
`java.lang.AssertionError: the finished case's ViewModel scope must be stopped before the next case installs Main`
(`evidence/red-mutation.log`, `evidence/red-mutation.xml`: `tests="2" skipped="0" failures="1" errors="0"`,
2026-12-18T14:16:18.252Z).

**Green.** With the join in place the same class reports `tests="2" skipped="0" failures="0" errors="0"`
(`evidence/TEST-com.naviveylin.platform.map.MapCanvasViewModelTeardownTest.xml`, 2026-12-18T14:17:36.682Z), the
class CI reddened reports `tests="6" skipped="0" failures="0" errors="0"`
(`evidence/TEST-com.naviveylin.platform.map.MapCanvasViewModelFreeDrivingStatusTest.xml`, 2026-12-18T14:17:25.565Z)
and the engine guard reports `tests="2" skipped="0" failures="0" errors="0"`
(`evidence/TEST-com.naviveylin.navigation.EngineMainDispatcherTeardownTest.xml`, 2026-12-18T14:17:25.510Z).

**Owning requirement.** `unit-test-suite-runtime` — *A finished case's ViewModel is joined before Main is restored*,
the requirement the delta adds beside *A finished case's screen is joined before Main is restored*.

**Owning guideline section.** `guidelines/BuildTests.md` §6b "Teardown, the Compose sandbox and geometry claims" —
the section that already owns "teardown — release what the test starts" and "a teardown that restores
`Dispatchers.Main` joins what it cancelled".

LOOP-ROUTE: guidelines/BuildTests.md §6b

surface: 1 shared rule + 1 new registry + 1 ViewModel seam/hook + 1 guard class with 2 cases added, 0 rewritten, 0 fixtures realigned — `tools/look.sh 'cancelScopeForTest'` over `app/src/test` (68 matches in 60 files) and `tools/look.sh 'MapCanvasViewModel('` over `app/src/test` (69 matches in 61 files); no construction site edited.

**Surface, counted before the plan was fixed** (`tools/look.sh 'cancelScopeForTest'` over `app/src/test`:
68 matches in 60 files; `tools/look.sh 'MapCanvasViewModel('` over `app/src/test`: 69 matches in 61 files): the
ViewModels are constructed directly in 61 test files, so the registration is a construction seam on `MapCanvasViewModel`
instead of a new helper call at each site — one rule to change, one new registry, one ViewModel seam, one factory
hook, and the construction of the existing sites unchanged. Four changed production/test-harness files plus one guard
class with two cases added, no existing case rewritten, no fixture realigned.

## What changes

`MapCanvasViewModel` gains the test-only construction hook `onCreatedForTest` (`:552`, `:647`), which
`MainDispatcherRule` points at the new `ViewModelUnderTestRegistry` for the duration of a case. The rule's
`finished` stops and joins every tracked ViewModel through the new `shutdownForTest`
(`MapCanvasViewModelCamera.kt:386`) — re-running the rule's scheduler drain within a bounded wait — **before**
`resetMain()`. In production the hook is null and nothing is retained.
