# agent-issue-loop — deltas

## ADDED Requirements

### Requirement: The start names the pre-screen boundary that offered the item

A successful pre-screen queue write SHALL record the reading's own identifier and the moment it read on
`.run.prescreen` as `id` and `at`. A start SHALL record the boundary it was offered at on `.current.boundary` and on
the item's `.live[]` entry as `{id, at}`, and `state.sh show` SHALL print that identifier and moment beside the
current item, so that a later queue replacement does not change which reading the item in flight names.

#### Scenario: A start names the boundary that offered it

- **WHEN** a pre-screen pass writes the queue, an item starts from it, and a later pre-screen pass replaces the
  queue before `state.sh show` is printed
- **THEN** the queue write records `.run.prescreen.id` and `.run.prescreen.at`, the start records the same boundary
  on `.current.boundary` and the item's `.live[]` entry, and `show` prints that identifier and moment beside the
  item rather than the later reading
- **Case**: `run#theStartNamesTheBoundaryThatOfferedIt`
