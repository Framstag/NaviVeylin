## MODIFIED Requirements

### Requirement: A module's failure set is independent of host load and concurrency

The module's failing classes SHALL be the same whether its suite runs on an idle host or a loaded one, at the declared
concurrency or in a single JVM. A case whose assertion reads rows a screen builds from a value the screen resolves
asynchronously SHALL await that slice — its rows, their order and its page row — and SHALL NOT await a proxy of it, such
as the loading row disappearing: on a loaded host the two hops land in either order, so the proxy is met by a template
built before the answer.

#### Scenario: Load does not change the failure set

- **WHEN** the module's suite runs at the declared concurrency while the host is otherwise loaded
- **THEN** the failing classes are exactly those of the same suite run on an idle host in a single JVM

#### Scenario: A formerly flaky case is decided by its subject

- **WHEN** the previously load-dependent cases run inside the full module suite
- **THEN** each is green in a forced repeated run whose tallies are recorded, and none of them passes
  or fails on the strength of elapsed real time

#### Scenario: The awaited car-list slice is the one the host's capacity builds

- **WHEN** the stored search history lands before the host's row capacity answer does, so the screen publishes a
  template built from the Car App Library's default 6 rows
- **THEN** the template a case waits on SHALL be the slice the host's capacity builds — `query-1 … query-8` with
  `More (3)` — and never the default-bound `query-1 … query-6` with `More (5)`
- **Case**: `auto: SearchHistoryScreenTest.theLoadedSliceIsTheHostsCapacitySlice`
