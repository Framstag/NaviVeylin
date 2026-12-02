# basemap-ui delta — the basemap state reaches the surface on the main dispatcher

## ADDED Requirements

### Requirement: Basemap state is published on the main dispatcher

The system SHALL apply every change of the basemap UI state that originates off the main thread on the
main dispatcher, so a surface that reads the state while it composes is never handed a write made on the
probe's IO worker or on the native download listener's own thread. The state SHALL NOT be applied on the
thread the work ran on, and a change SHALL become visible only once the main dispatcher has run.

#### Scenario: the probe's result is published on main

- **GIVEN** the basemap probe's IO work runs on a dispatcher of its own
- **WHEN** the probe has produced a result and the main dispatcher has not run yet
- **THEN** the UI state is unchanged
- **WHEN** the main dispatcher then runs
- **THEN** the UI state carries the probe's result
- **Case**: `BasemapSourceSelectionTest#theProbesResultIsPublishedOnTheMainDispatcher`

#### Scenario: the download listener's state is published on main

- **GIVEN** the native download listener is called from the download service's own thread
- **WHEN** that listener reports a completion and the main dispatcher has not run yet
- **THEN** the UI state is unchanged
- **WHEN** the main dispatcher then runs
- **THEN** the UI state carries the completed download's progress
- **Case**: `BasemapSourceSelectionTest#theDownloadCompletionsStateIsPublishedOnTheMainDispatcher`
