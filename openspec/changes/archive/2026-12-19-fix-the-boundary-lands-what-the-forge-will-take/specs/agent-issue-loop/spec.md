## ADDED Requirements

### Requirement: The item boundary re-reads the open requests and lands what the forge will take

At every item boundary the run SHALL re-read the open requests and their per-request `mergeable`/`checks` state, SHALL
land each request the forge will take through the close phase's own landing arm, SHALL record a request whose merge
the base already carries, and SHALL advance its base from the landing before the next item starts.

#### Scenario: A request that became mergeable at the boundary is landed

- **WHEN** an open request reads `MERGEABLE` with passing checks when the run reaches the item boundary
- **THEN** the run asks the forge to land it through the close's own landing arm, records the landing as `pr-merged`
  with `landing=forge`, advances the base to the forge's merge, and starts the next item on that base
- **Case**: `run#aBoundaryLandsWhatTheForgeWillTake`
