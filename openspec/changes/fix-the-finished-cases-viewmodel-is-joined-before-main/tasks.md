# Tasks — fix-the-finished-cases-viewmodel-is-joined-before-main

- [x] 1.1 Red asserted on the base's behaviour: run
      `./gradlew :app:testMobileDebugUnitTest --tests 'com.naviveylin.platform.map.MapCanvasViewModelTeardownTest' -PforceTests -PjvmTestsOnly --no-build-cache`
      before the production change; verify the build fails with
      `java.lang.AssertionError: the finished case's ViewModel scope must be stopped before the next case installs Main`
      and keep `evidence/red-base.log` (`tests="2" skipped="0" failures="1" errors="0"`, 2026-12-18T14:14:04.019Z).
- [x] 1.2 Add the ViewModel-side seam `shutdownForTest` (`MapCanvasViewModelCamera.kt:386`) and the construction
      hook `onCreatedForTest` (`MapCanvasViewModel.kt:552`, `:647`).
- [x] 1.3 Add `app/src/test/java/com/naviveylin/test/ViewModelUnderTest.kt`: `track` (`:33`), `shutdownAll`
      (`:43`) and `viewModelsThatOutlivedTheirTeardownForTest` (`:57`).
- [x] 1.4 Change `MainDispatcherRule` to point the hook at the registry in `starting` and stop/join the case's
      ViewModels **before** `resetMain()` in `finished` (`MainDispatcherRule.kt:35`, `:44`).
- [x] 1.5 Add the guard class `app/src/test/java/com/naviveylin/platform/map/MapCanvasViewModelTeardownTest.kt`:
      case `aCaseThatEndsWithAViewModelLeakingMainWork` (`:80`) leaves a real-thread `Default` loop dispatching on
      `Dispatchers.Main` plus a `NonCancellable` 150 ms tail; case
      `bTheFinishedCasesViewModelIsStoppedBeforeMainIsRestored` (`:101`) asserts the scope is stopped, the tail
      completed, the registry reports none outliving teardown, and Main is usable again.
- [x] 1.6 Green focused run of the guard and the affected classes: `MapCanvasViewModelTeardownTest`
      `tests="2" failures="0"`, `MapCanvasViewModelFreeDrivingStatusTest` `tests="6" failures="0"`,
      `EngineMainDispatcherTeardownTest` `tests="2" failures="0"`; copy the XMLs into `evidence/`.
- [x] 1.7 Falsification: comment out `ViewModelUnderTestRegistry.shutdownAll { … }` in `MainDispatcherRule.finished`,
      run the guard, verify `tests="2" failures="1"` (`evidence/red-mutation.log`,
      `evidence/red-mutation.xml`, 2026-12-18T14:16:18.252Z), restore the file byte for byte, and re-run green.
- [x] 1.8 Classify the delta's new requirement in `tools/feature-list/specs.json` and archive the change with the
      delta it merges (`openspec archive --yes`).
