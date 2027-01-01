# Spec Delta — auto/navigation-view

## REMOVED Requirements

### Requirement: Navigation ends when the car session ends after arrival

**Reason**: unplugging the projecting phone before arrival now counts as a navigation stop — the driver
leaves the car and stops navigating — so a session end always ends active navigation and records the last
navigation stop (spec: `last-navigation-stop`). Keeping navigation alive on the phone after unplug was the
behaviour that lost the parking place.

**Migration**: replaced by "Navigation ends when the car session ends"; all shipped scenarios carry over, with
the before-arrival scenario reversed from "navigation continues" to "navigation ends".

## ADDED Requirements

### Requirement: Navigation ends when the car session ends

When the car session ends while navigation is active, the system SHALL end that navigation whether or not the
destination had been reached, following the established stop path and recording the last navigation stop
(spec: `last-navigation-stop`). Reaching the destination while the session is live SHALL NOT end navigation on
its own.

#### Scenario: Session ends after arrival — navigation ends

- **WHEN** the car session ends while navigation is active and the destination had been reached
- **THEN** navigation SHALL end: route guidance stops, the host navigation session ends and the ongoing notification is removed
- **AND** the transition SHALL follow the established stop path, so the car behaviours specified for a user-initiated stop (navigation view leaves, a leaveable root remains) hold unchanged
- **Case**: `auto: SessionEndArrivalDecisionTest.sessionEndAfterArrivalEndsNavigation`

#### Scenario: Session ends before arrival — navigation ends

- **WHEN** the car session ends while navigation is active and the destination had not been reached
- **THEN** navigation SHALL end
- **AND** the phone SHALL stop its guidance and remove its ongoing notification
- **Case**: `auto: SessionEndArrivalDecisionTest.sessionEndBeforeArrivalEndsNavigation`

#### Scenario: Arrival alone does not end navigation

- **WHEN** the destination is reached while the car session is still live
- **THEN** navigation SHALL keep running with its guidance and travel estimate (arrival alone is not a stop)
- **Case**: `auto: SessionEndArrivalDecisionTest.arrivalAloneDoesNotEndNavigation`

#### Scenario: Session ends while no navigation is active

- **WHEN** the car session ends and no navigation is active
- **THEN** nothing SHALL change: no error, no navigation state transition
- **Case**: `auto: SessionEndArrivalDecisionTest.sessionEndWithNoNavigationIsANoOp`

#### Scenario: Exit is confined when the host is already gone

- **WHEN** the car session ends after the host connection is gone
- **THEN** navigation SHALL still end, and no exception SHALL escape the session lifecycle callback
- **Case**: `auto: SessionEndArrivalDecisionTest.aThrowingStopDoesNotEscapeTheLifecycleCallback`

#### Scenario: End decision is diagnosable without coordinates

- **WHEN** the session ends and the end decision is taken
- **THEN** a diagnostics line SHALL record the decision (whether navigation was ended and the remaining distance in metres when it is known)
- **AND** it SHALL carry no coordinates
- **Case**: `auto: SessionEndArrivalDecisionTest.theDecisionLineNamesTheOutcomeWithoutACoordinate`
