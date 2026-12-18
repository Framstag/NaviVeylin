## ADDED Requirements

### Requirement: A base that carries an unpublished landing is not refused before the first item, so the next reset drops it silently

A base that carries an unpublished landing is not refused before the first item, so the next reset drops it silently


#### Scenario: theBaseAheadOfItsRemoteIsRefused

- **WHEN** the state the item names is present
- **THEN** the change this item names holds
- **Case**: `run#theBaseAheadOfItsRemoteIsRefused`

