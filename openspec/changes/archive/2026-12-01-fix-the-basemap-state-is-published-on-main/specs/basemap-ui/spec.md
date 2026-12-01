## ADDED Requirements

### Requirement: Publish basemap state on the main thread

The system SHALL publish every change of the basemap section's UI state on the main thread, whatever thread produced
it — the source probe, a repository install's progress callback, or a native download listener — so that no view in the
hierarchy is touched from a background thread.

#### Scenario: A source probe's result publishes on the main thread

- **WHEN** the basemap section is composed and the view model probes the active source on a background dispatcher
- **THEN** the probed state is published on the main dispatcher
- **AND** the section recomposes on the main thread, not on the probing one

#### Scenario: A repository install's progress publishes on the main thread

- **WHEN** a repository basemap install reports progress, completion, cancellation or failure from the install's own
  coroutine
- **THEN** each of those state changes is published on the main dispatcher

#### Scenario: A native download listener publishes on the main thread

- **WHEN** the shipped provider's native download listener reports progress or completion on its own thread
- **THEN** the state change is published on the main dispatcher
