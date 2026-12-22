## ADDED Requirements

### Requirement: A finished case's ViewModel is joined before Main is restored

A unit-test rule that installs `Dispatchers.Main` SHALL stop every `MapCanvasViewModel` the finished case built and
SHALL wait until its `viewModelScope` is complete before it calls `Dispatchers.resetMain()`. The wait SHALL re-run
the caller's drain — the case's test scheduler — instead of blocking the thread that owns that scheduler, SHALL be
bounded, and SHALL fail the case when the bound expires.

#### Scenario: The ViewModel of a finished case is stopped before the next case installs Main

- **WHEN** a case leaves a coroutine of a `MapCanvasViewModel` it built dispatching on `Dispatchers.Main`, and the
  case's body returns
- **THEN** the ViewModel's `viewModelScope` is no longer active when the next case installs its Main dispatcher
- **AND** `Dispatchers.Main` is usable in that next case, raising no
  `Dispatchers.Main is used concurrently with setting it`
- **Case**: `MapCanvasViewModelTeardownTest#bTheFinishedCasesViewModelIsStoppedBeforeMainIsRestored`
  (`app/src/test/java/com/naviveylin/platform/map/MapCanvasViewModelTeardownTest.kt:101`)

#### Scenario: The teardown waits for a cancel that returns immediately

- **WHEN** the finished case's `MapCanvasViewModel` holds work at a point its `cancel()` cannot interrupt
- **THEN** the teardown returns only after that work has completed
- **AND** the registry reports no ViewModel of the finished case outliving its teardown
- **Case**: `MapCanvasViewModelTeardownTest#bTheFinishedCasesViewModelIsStoppedBeforeMainIsRestored`
  (`app/src/test/java/com/naviveylin/platform/map/MapCanvasViewModelTeardownTest.kt:101`)
