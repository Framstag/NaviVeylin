# Delta: next-turn-overlay (added: an unpublished live distance falls back to the step's leg distance)

## ADDED Requirements

### Requirement: An unpublished live distance is not a fabricated zero

The overlay SHALL show a distance to the announced manoeuvre even when the engine has not published the step's
live `remainingDistance` yet: an absent or `NaN` `remainingDistance` SHALL fall back to the step's own leg
distance — the distance to its manoeuvre the route description list already shows — rather than a fabricated
`0 m` while the manoeuvre is still ahead. A `remainingDistance` the engine has published SHALL be shown
unchanged, including a known `0.0`.

#### Scenario: An absent live distance falls back to the step's own leg distance

- **WHEN** the engine has not published the announced step's `remainingDistance`
- **THEN** the overlay SHALL show that step's own leg distance
- **AND** it SHALL NOT show `0 m` for a manoeuvre that is still ahead
- **Case**: `core: RemainingMetersTest` "an absent live distance falls back to the step's own leg distance, never 0 m"

#### Scenario: A NaN live distance falls back to the step's own leg distance

- **WHEN** the announced step's `remainingDistance` is `NaN`
- **THEN** the overlay SHALL show that step's own leg distance
- **Case**: `core: RemainingMetersTest` "a NaN live distance falls back to the step's own leg distance, never 0 m"

#### Scenario: A published live distance is shown unchanged

- **WHEN** the engine has published the announced step's `remainingDistance`
- **THEN** the overlay SHALL show that published distance
- **Case**: `core: RemainingMetersTest` "a known live remaining distance is used as published"

#### Scenario: A known zero live distance stays zero

- **WHEN** the announced step's `remainingDistance` is `0.0`
- **THEN** the overlay SHALL show `0 m`, because a known zero is the manoeuvre being at hand, not an absent value
- **Case**: `core: RemainingMetersTest` "a known zero live distance is shown as zero, not replaced by the leg distance"
