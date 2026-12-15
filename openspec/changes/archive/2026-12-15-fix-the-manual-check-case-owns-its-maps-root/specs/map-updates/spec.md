# map-updates — deltas

## MODIFIED Requirements

### Requirement: Leftover staging data is removed on the app-start path only

The app-start path SHALL remove the staging directories an earlier attempt left in the maps tree. A check the
user runs on demand SHALL leave them alone, because a transfer of the running process may be writing them — the
directory **and** the bytes already written into it. The case that asserts this SHALL run in a class whose maps
root no process-start check writes: the root is `filesDir/maps`, shared with the check `NaviVeylinApp.onCreate`
starts on a background dispatcher, so the class that asserts on that tree SHALL run without that application.

#### Scenario: The app start removes a leftover

- **WHEN** the app starts and such a leftover is present
- **THEN** the leftover is removed
- **AND** the installation it belonged to is unchanged and still usable

#### Scenario: A check on demand leaves a leftover alone

- **WHEN** the user runs the check on demand
- **THEN** no staging data is removed
- **AND** an update that is transferring at the time can still write into it
- **Case**: `MapUpdatesTest.aManualCheckLeavesStagingDataAlone`

#### Scenario: The case that asserts it runs where no app-start check shares its root

- **WHEN** the class asserting that a check on demand leaves staging data alone runs
- **THEN** the application under it starts no update check, so no sweep of the maps root races the case
- **Case**: `MapUpdatesTest.theProcessStartCheckDoesNotShareThisClassesMapsRoot`
