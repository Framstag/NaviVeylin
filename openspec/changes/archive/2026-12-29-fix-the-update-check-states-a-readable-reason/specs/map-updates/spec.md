# map-updates — deltas

## MODIFIED Requirements

### Requirement: The user can run the check on demand

The map manager screen SHALL offer a control that runs the same comparison the daily check runs. The
control SHALL report when the last completed check ran and what it found, and that report SHALL stay
visible until the next check. A completed manual check SHALL count as the day's check. A check that did
not complete SHALL state a localized reason for the failure, never a failure's class name.

#### Scenario: The control reports what the check found

- **WHEN** the user runs the check and it completes
- **THEN** the control reports when the check completed and how many updates it found or that none were found
- **AND** the update list reflects the same result

#### Scenario: The report stays until the next check

- **WHEN** a check has reported its outcome and the user interacts with the screen without checking again
- **THEN** the report is still shown

#### Scenario: A manual check defers the next automatic one

- **WHEN** the user runs a manual check and the app starts within 24 hours of it
- **THEN** the app start issues no comparison request

#### Scenario: A manual check that cannot complete is reported as such

- **WHEN** the repository is unreachable during a manual check
- **THEN** the control reports that the check did not complete and a localized reason for the failure, never the failure's class name
- **AND** the previously shown update state is not replaced by an update
- **Case**: `MapUpdatesSectionTest.aCheckFailureStatesEachRepositoryFailuresLocalizedReason`

#### Scenario: An unmapped check failure falls back to the generic message

- **WHEN** a manual check fails for a reason with no specific localized wording
- **THEN** the control reports that the check did not complete without naming the failure's class
- **Case**: `MapUpdatesSectionTest.anUnmappedCheckFailureFallsBackToTheGenericMessage`
