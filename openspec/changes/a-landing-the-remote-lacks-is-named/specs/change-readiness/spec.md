## ADDED Requirements

### Requirement: The run's report counts a landing the remote never received as landed, so a reset base keeps a closure that cites work i

The run's report counts a landing the remote never received as landed, so a reset base keeps a closure that cites work it does not hold


#### Scenario: anUnpublishedLandingIsNamed

- **WHEN** the state the item names is present
- **THEN** the change this item names holds
- **Case**: `land#anUnpublishedLandingIsNamed`

#### Scenario: aPublishedLandingIsCounted

- **WHEN** the case is exercised
- **THEN** it answers as the item's record states
- **Case**: `land#aPublishedLandingIsCounted`

