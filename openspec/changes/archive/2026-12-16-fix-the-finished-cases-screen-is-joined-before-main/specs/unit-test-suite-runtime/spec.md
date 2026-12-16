## ADDED Requirements

### Requirement: A finished case's screen is joined before Main is restored

A unit-test rule that installs `Dispatchers.Main` SHALL stop every car screen the finished case built and SHALL wait
until that screen's scope is complete before it calls `Dispatchers.resetMain()`. The wait SHALL re-run the caller's
drain — the case's test scheduler and the paused main looper — instead of blocking the thread that owns that
scheduler, SHALL be bounded, and SHALL fail the case when the bound expires.

#### Scenario: The screen of a finished case is stopped before the next case installs Main

- **WHEN** a case leaves a coroutine of a screen it built dispatching on `Dispatchers.Main`, and the case's body
  returns
- **THEN** the screen's scope is no longer active when the next case installs its Main dispatcher
- **AND** `Dispatchers.Main` is usable in that next case, raising no
  `Dispatchers.Main is used concurrently with setting it`
- **Case**: `MapScreenTeardownTest#bTheFinishedCasesScreenIsStoppedBeforeMainIsRestored`
  (`auto/src/test/java/com/naviveylin/auto/map/MapScreenTeardownTest.kt:128`)

#### Scenario: The teardown waits for a cancel that returns immediately

- **WHEN** the finished case's screen holds work at a point its `cancel()` cannot interrupt
- **THEN** the teardown returns only after that work has completed
- **AND** the registry reports no screen of the finished case outliving its teardown
- **Case**: `MapScreenTeardownTest#bTheFinishedCasesScreenIsStoppedBeforeMainIsRestored`
  (`auto/src/test/java/com/naviveylin/auto/map/MapScreenTeardownTest.kt:128`)
