## ADDED Requirements

### Requirement: A base whose own CI answers no opinion does not refuse the start

The run's base-CI check SHALL refuse the start only when the base's own CI answers something other than
`success`, `passing`, `''`, `skipped` or `cancelled`. An empty, skipped or cancelled reading SHALL be noted as a
reading not applied and the run SHALL continue to its queue; `failure`, `timed_out` and `startup_failure` SHALL
still stop the run at exit 3 and emit `base-ci-red` naming the reading.

#### Scenario: A cancelled base run is noted, while a failure still refuses the start

- **WHEN** the base's CI command answers `cancelled` and then, in a fresh project, answers `failure`
- **THEN** the `cancelled` run starts and exits 0, emits the note naming `cancelled` as a reading not applied, and
  never emits a red base; the `failure` run stops at exit 3 and emits the red-base reading it refused
- **Case**: `run#aCancelledBaseRunIsNotARedBase`
