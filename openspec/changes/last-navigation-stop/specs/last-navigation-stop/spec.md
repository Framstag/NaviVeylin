# Last Navigation Stop Specification

## Purpose

Records the place where the last navigation session stopped — with its wall-clock date and time and an
uncertainty radius — and offers it from the phone and Android Auto search surfaces for 24 hours, so a driver
can find a parked vehicle again.

## ADDED Requirements

### Requirement: A navigation stop records the last available fix

Ending a navigation session — by explicit stop or by an Android Auto session end — SHALL record the most
recent position fix available for the session, its reported horizontal accuracy, and the wall-clock date and
time of the stop. A stop SHALL overwrite the previous record. When the session held no fix, the planned
destination point SHALL be recorded with unknown accuracy.

#### Scenario: Explicit stop records the last fix

- **WHEN** navigation is active with a known position fix and the user stops navigation
- **THEN** the store SHALL hold a record with that fix's latitude, longitude and reported accuracy
- **AND** the record's stop time SHALL be the moment of the stop
- **Case**: `app: LastNavigationStopRecordingTest.explicitStopRecordsTheLastFix`

#### Scenario: Stop after a fix gap uses the last available fix

- **WHEN** navigation received a fix, then received none for a while, and is then stopped
- **THEN** the record SHALL use the most recent fix received before the stop, with its accuracy
- **Case**: `app: LastNavigationStopRecordingTest.stopAfterFixGapUsesLastAvailableFix`

#### Scenario: A second stop replaces the first record

- **WHEN** a record exists and the user navigates and stops again
- **THEN** exactly one record SHALL exist and it SHALL carry the newer stop's fix and time
- **Case**: `app: LastNavigationStopRepositoryTest.aSecondStopReplacesTheFirstRecord`

#### Scenario: No fix in the session falls back to the destination point

- **WHEN** a navigation session ends without any position fix having been received
- **THEN** the record SHALL carry the planned destination point
- **AND** its accuracy SHALL be recorded as unknown
- **Case**: `app: LastNavigationStopRecordingTest.noFixFallsBackToDestinationPoint`

#### Scenario: Session end before arrival stops navigation and records the stop

- **WHEN** the car session ends while navigation is active and the destination was not reached
- **THEN** navigation SHALL end
- **AND** the stop SHALL be recorded from the last available fix
- **Case**: `auto: NavigationSessionLastStopTest.sessionEndBeforeArrivalRecordsTheStop`

### Requirement: The stop record expires after 24 hours

A stop record SHALL be offered only while its stop time is at most 24 hours in the past. An older record SHALL
NOT be shown on either surface and SHALL be deleted from storage, so no stored coordinate outlives the window.
Expiry SHALL be applied when the store is loaded and whenever the record is read.

#### Scenario: Record within 24 hours is offered

- **WHEN** the stop time is less than 24 hours in the past
- **THEN** the record SHALL be offered by the search surfaces
- **Case**: `app: LastNavigationStopRepositoryTest.recordWithinTwentyFourHoursIsOffered`

#### Scenario: Record older than 24 hours is neither offered nor kept

- **WHEN** the stop time is more than 24 hours in the past and the record is read
- **THEN** the record SHALL NOT be offered
- **AND** the stored record SHALL be deleted
- **Case**: `app: LastNavigationStopRepositoryTest.recordOlderThanTwentyFourHoursIsDeleted`

#### Scenario: Expired record is deleted when the store loads

- **WHEN** the app starts and the stored record is older than 24 hours
- **THEN** the store SHALL hold no record
- **AND** the stored file SHALL be removed
- **Case**: `app: LastNavigationStopRepositoryTest.expiredRecordIsDeletedOnLoad`

### Requirement: The uncertainty radius is the fix's reported accuracy

The record SHALL carry the last fix's reported horizontal accuracy as its uncertainty radius in metres. The
surfaces SHALL round that radius to a readable value (47 m reads as 50 m) and draw a circle of that radius
around the point. When the accuracy is unknown, the radius SHALL be 50 m and the display SHALL show a textual
hint that the accuracy is unknown.

#### Scenario: Known accuracy sets the radius and the rounded wording

- **WHEN** the last fix reports 47 m horizontal accuracy
- **THEN** the record's radius SHALL be 47 m
- **AND** the displayed radius wording SHALL say 50 m
- **Case**: `app: LastNavigationStopDisplayTest.knownAccuracySetsRadiusAndRoundedText`

#### Scenario: Unknown accuracy falls back to 50 m with a hint

- **WHEN** the last fix reports unknown accuracy
- **THEN** the record's radius SHALL be 50 m
- **AND** the display SHALL show the textual hint that the accuracy is unknown
- **Case**: `app: LastNavigationStopDisplayTest.unknownAccuracyFallsBackToFiftyMetresWithHint`

#### Scenario: Radius circle on the phone uses the stored radius

- **WHEN** the stop is shown on the phone map or details view
- **THEN** a circle of the stored radius in metres SHALL be drawn around the stop point
- **Case**: `app: LastNavigationStopOverlayTest.circleUsesTheStoredRadius`

#### Scenario: Radius circle on the car details preview uses the stored radius

- **WHEN** the stop is opened on the Android Auto destination details screen
- **THEN** a circle of the stored radius in metres SHALL be drawn around the stop point in the preview
- **Case**: `auto: DetailsScreenLastStopTest.previewShowsCircleOfStoredRadius`

### Requirement: The stop is offered as a search suggestion on the phone

When the phone search dialog is open in Places mode with an empty query and a live stop record exists, the
dialog SHALL show one row with the stop name, its date and time, and its radius wording, above the favorite
rows. Typing SHALL hide the row and clearing SHALL restore it. Tapping the row SHALL open the location details
with Show and Navigate.

#### Scenario: Row shown on empty query

- **WHEN** the search dialog opens in Places mode with an empty query and a live record exists
- **THEN** the last-stop row SHALL be visible
- **Case**: `app: SearchPanelComposeTest.lastStopRowShownOnEmptyQuery`

#### Scenario: Row hidden while typing and restored on clear

- **WHEN** the user types a query and then clears it
- **THEN** the last-stop row SHALL be hidden while the query is non-empty
- **AND** it SHALL reappear when the query is cleared
- **Case**: `app: SearchPanelComposeTest.lastStopRowHiddenWhileTypingAndRestoredOnClear`

#### Scenario: Row carries name, date, time and radius

- **WHEN** the last-stop row is shown
- **THEN** it SHALL display the stop name, the stop's date and time, and the radius wording
- **Case**: `app: SearchPanelComposeTest.lastStopRowCarriesNameDateAndRadius`

#### Scenario: Row sits above the favorite rows

- **WHEN** a live stop record and favorite locations both exist
- **THEN** the last-stop row SHALL appear above the favorite rows
- **Case**: `app: SearchPanelComposeTest.lastStopRowSitsAboveFavorites`

#### Scenario: Tapping the row opens details with Show and Navigate

- **WHEN** the user taps the last-stop row
- **THEN** the location details sheet SHALL open for the stop location
- **AND** it SHALL offer Show and Navigate
- **Case**: `app: SearchPanelComposeTest.lastStopRowOpensDetails`

#### Scenario: No row without a live record

- **WHEN** no record exists or it has expired
- **THEN** the last-stop row SHALL NOT be shown
- **Case**: `app: SearchPanelComposeTest.lastStopRowAbsentWithoutRecord`

### Requirement: The stop is offered as a search suggestion on Android Auto

When the Android Auto search template has an empty query and a live stop record exists, the template SHALL
show one row with the stop name, its date and time, and its radius wording. Typing SHALL replace it with
search results and clearing SHALL restore it. Tapping the row SHALL open the destination details screen with
Show on map and Navigate to.

#### Scenario: Car row shown on empty query

- **WHEN** the car search template opens with an empty query and a live record exists
- **THEN** the last-stop row SHALL be shown
- **Case**: `auto: SearchScreenLastStopTest.rowShownOnEmptyQuery`

#### Scenario: Car row carries name, date, time and radius

- **WHEN** the car last-stop row is built
- **THEN** it SHALL carry the stop name, date, time and radius wording
- **Case**: `auto: SearchScreenMapperTest.buildLastStopRow_carriesNameDateAndRadius`

#### Scenario: Car row hidden after expiry

- **WHEN** the record is older than 24 hours
- **THEN** the car row SHALL NOT be shown
- **Case**: `auto: SearchScreenLastStopTest.rowHiddenWhenRecordExpired`

#### Scenario: Typing replaces the car row and clearing restores it

- **WHEN** the driver types a query and then clears it
- **THEN** the last-stop row SHALL be replaced by search results while typing
- **AND** it SHALL reappear when the field is cleared
- **Case**: `auto: SearchScreenLastStopTest.typingReplacesRowAndClearingRestores`

#### Scenario: Car row tap opens details

- **WHEN** the driver taps the last-stop row
- **THEN** the destination details screen SHALL open for the stop location
- **Case**: `auto: SearchScreenLastStopTest.rowTapOpensDetails`

### Requirement: The stop record is shared and survives restarts

The stop record SHALL persist across app restarts in app-internal storage and SHALL be read from one shared
store by the phone and Android Auto surfaces, so a stop recorded on one surface is offered on the other until
it expires. One record SHALL exist at a time.

#### Scenario: Record survives restart

- **WHEN** a stop is recorded and the app is fully restarted
- **THEN** the record SHALL still be offered within its 24-hour window
- **Case**: `app: LastNavigationStopRepositoryTest.recordSurvivesRestart`

#### Scenario: Phone-recorded stop is offered on the car

- **WHEN** a stop was recorded while the phone surface was active
- **THEN** the car search suggestion SHALL offer that record within its window
- **Case**: `auto: SearchScreenLastStopTest.phoneRecordedStopIsOfferedOnCar`

#### Scenario: Car-recorded stop is offered on the phone

- **WHEN** a stop was recorded while the car surface was active
- **THEN** the phone search suggestion SHALL offer that record within its window
- **Case**: `app: SearchPanelComposeTest.carRecordedStopIsOfferedOnPhone`

### Requirement: Both surfaces word the stop from shared labels

Phone and Android Auto SHALL word the row from the same string resources: the same stop name, date/time
format and radius wording, including the unknown-accuracy hint. Only the container differs — a list row on
the phone, a template Row on the car.

#### Scenario: Same wording on both surfaces

- **WHEN** the same stop record is worded for the phone and for the car
- **THEN** the stop name, date/time text and radius wording SHALL be identical
- **Case**: `app: LastNavigationStopLabelsTest.phoneAndCarUseTheSameWording`

#### Scenario: Unknown-accuracy hint present on the car row

- **WHEN** the record's accuracy is unknown
- **THEN** the car row SHALL carry the same unknown-accuracy hint text as the phone row
- **Case**: `auto: SearchScreenMapperTest.buildLastStopRow_unknownAccuracyShowsHint`

### Requirement: Diagnostics name the stop record without coordinates

Diagnostics and log lines about the stop record SHALL name only its presence, its age in hours and its radius
in metres; no coordinate and no coordinate word SHALL be logged.

#### Scenario: Diagnostics line carries no coordinate

- **WHEN** a navigation stop is recorded and logged
- **THEN** the diagnostics line SHALL carry no latitude and no longitude
- **Case**: `app: LastNavigationStopRecordingTest.diagnosticsCarryNoCoordinate`
