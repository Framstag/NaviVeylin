# Spec Delta — auto-favorites

## ADDED Requirements

### Requirement: A wait that publishes nothing is bounded and offers its own exit

The car favourites screen SHALL bound the started period's wait for its first publication. The loading row
means that the store is initialising, which the screen cannot keep claiming once that bound is spent: after the
bound elapses with no publication the screen SHALL report the store as unavailable, SHALL NOT show the loading
row, and SHALL offer one header action titled `refresh` that ends the period's observation and starts it again
under a fresh bound. The wait's trip SHALL be recorded once per bound, coordinate-free (counts and flags only).
A publication that arrives before the bound is spent SHALL leave the state exactly as it is today.

#### Scenario: A wait that published nothing past its bound is reported as unavailable

- **WHEN** the car favourites screen's started period has published no state within its bound
- **THEN** the screen SHALL show the unavailable row
- **AND** it SHALL NOT show the loading row
- (`FavoritesScreenTest.aWaitWithNoPublicationIsBoundedByTheUnavailableRow`)

#### Scenario: The bounded wait offers its own exit

- **WHEN** the screen's bound is spent
- **THEN** the header SHALL carry exactly one end action, titled `refresh`
- (`FavoritesScreenTest.aWaitWithNoPublicationIsBoundedByTheUnavailableRow`)

#### Scenario: The exit re-observes the store under a fresh bound

- **WHEN** the exit is taken from the spent state
- **THEN** the period's observation SHALL be started again, so the store's initialisation is attempted again
- **AND** the screen SHALL show the loading row until the fresh bound is spent
- (`FavoritesScreenTest.theWaitsExitRestartsTheObservationInsideAFreshBound`)
