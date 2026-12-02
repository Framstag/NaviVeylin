# current-road-info

## Purpose

Report and display the name, reference, and type of the road the vehicle is currently on during an active navigation session, giving the driver immediate spatial context.

## Requirements

### Requirement: Current road info is reported during navigation
The system SHALL report the name, reference, and type of the road the vehicle is currently on during an active navigation session.

#### Scenario: Vehicle on named road
- **GIVEN** an active navigation session
- **WHEN** the vehicle is on a road with a name, reference, and type
- **THEN** the road info overlay shows the road's name, ref, and type

#### Scenario: Road has no name
- **GIVEN** an active navigation session
- **WHEN** the vehicle is on a road without a name tag
- **THEN** the road info overlay shows an empty name
- **AND** the ref and type are still shown if available

#### Scenario: Vehicle off-route
- **GIVEN** an active navigation session
- **WHEN** the vehicle is off the planned route
- **THEN** the road info overlay shows "Offroad"
- **AND** the next-turn instructions remain visible

### Requirement: Current road info is displayed in the route status view
The system SHALL display the current road information as the first row inside the NavigationStateOverlay card, above the ETA/Dist/Speed stats row.

#### Scenario: Road info visible during navigation
- **GIVEN** an active navigation session with road info available
- **WHEN** a position estimate is received
- **THEN** the road info row shows the road reference, type, and name in a single line
- **AND** the row uses the same font size and styling as the route status labels

#### Scenario: Road info row larger font
- **WHEN** the road info row is displayed
- **THEN** the road name SHALL use a slightly larger font size than the previous `bodyMedium` style (e.g. `titleMedium`)

#### Scenario: Road info row centered
- **WHEN** the road info row is displayed
- **THEN** the road name SHALL be horizontally centered within the card

#### Scenario: No road info available
- **GIVEN** an active navigation session
- **WHEN** no road info is available (off-route, unnamed road, etc.)
- **THEN** the road info row is hidden
- **AND** the next-turn instructions remain visible

### Requirement: Road info uses DescriptionService lookup at current position
The system SHALL report the name, reference, and type of the road the vehicle is currently on during an active navigation session, taken from the route's resolved way at the current position — not from an area search at the coordinate. When the vehicle is off the planned route, the system SHALL fall back to the bearing-aware road lookup at the estimated position.

#### Scenario: Data source
- **GIVEN** a position estimate from the navigation engine with the vehicle on the planned route
- **WHEN** the system looks up road info
- **THEN** it uses the route's resolved way at the current point (name, ref, type)
- **AND** no area search is performed at the coordinate

#### Scenario: On-route road info from the route
- **GIVEN** an active navigation session with the vehicle on the planned route
- **WHEN** a position estimate is received
- **THEN** the road info comes from the route's way at the current point (name, ref, type)
- **AND** no area search is performed at the coordinate

#### Scenario: Road info updates on street change
- **GIVEN** an active navigation session
- **WHEN** the vehicle moves onto a different way of the route
- **THEN** the road info updates to the new way's name, ref, and type

#### Scenario: Off-route road info via bearing-aware lookup
- **GIVEN** an active navigation session
- **WHEN** the vehicle is off the planned route
- **THEN** the road info comes from the bearing-aware road lookup at the estimated position
- **AND** the next-turn instructions remain visible

#### Scenario: Road info lookup is throttled
- **GIVEN** frequent position updates
- **WHEN** a position update arrives less than 2 seconds after the last lookup
- **THEN** the lookup is skipped
- **AND** the previous road info remains displayed

#### Scenario: Road info lookup skips small movements
- **GIVEN** the vehicle has moved less than ~50 meters since the last lookup
- **WHEN** a position update arrives
- **THEN** the lookup is skipped
- **AND** the previous road info remains displayed

### Requirement: Current road info shown in free driving (no active route)

The system SHALL display the current road's name and ref on the phone map when no route is active, derived from the bearing-aware road lookup at the GPS position, so the driver sees the street they are driving on without starting navigation. The label SHALL be anchored at the bottom-center of the map by default. In FREE_DRIVE, when the active follow anchor preset is in the bottom row, the label SHALL be anchored at the top-center instead, so it never covers the vehicle marker; when the preset is in the top row, the label SHALL be anchored at the bottom-center. In BROWSE the label SHALL stay at the bottom-center whatever preset the free-driving picker holds: BROWSE applies no vehicle anchor preset (`map-modes` — "Browse re-center"), so the vehicle sits at the centre of the map and the label cannot cover it, and the inset the label reserves below the vehicle SHALL follow the same rule. Top placement SHALL clear the status-bar/front-camera safe area on the phone (the map renders edge-to-edge, so the top-safe inset from the system window insets must be applied) — same rule that keeps every other top-mounted overlay clear of the camera. The row rule matches the Android Auto free-driving and browse labels (same rows, same behavior — parity rule).

#### Scenario: Street label shown while driving

- **GIVEN** the phone map is visible and no route is active
- **WHEN** the GPS position is on a road with a name or ref
- **THEN** the map shows a street label with the road's ref and name (e.g. "B 1 Hauptstrasse"), anchored at the bottom-center
- **Case**: `FreeDrivingStreetPillComposeTest#pillAtBottomCenterByDefault`

#### Scenario: Street label moves to the top for bottom-row anchors

- **GIVEN** the phone map is in FREE_DRIVE and no route is active
- **WHEN** the active follow anchor preset is in the bottom row (bottom-center, bottom-left, bottom-right, bottom-far-left, bottom-far-right) and the GPS position is on a road with a name or ref
- **THEN** the street label is shown at the top-center of the map, clear of the vehicle marker
- **Case**: `FreeDrivingStreetPillComposeTest#pillMovesToTopForWholeBottomRow`

#### Scenario: Street label moves to the top for the bottom-center anchor

- **GIVEN** the phone map is in FREE_DRIVE and no route is active
- **WHEN** the active follow anchor preset is bottom-center and the GPS position is on a road with a name or ref
- **THEN** the street label is shown at the top-center of the map, clear of the vehicle marker
- **Case**: `FreeDrivingStreetPillComposeTest#pillMovesToTopCenterForBottomCenterAnchor`

#### Scenario: Browse keeps the street label at the bottom

- **GIVEN** the phone map is in BROWSE (follow off, no route active)
- **WHEN** the stored free-driving anchor preset is in the bottom row and the GPS position is on a road with a name or ref
- **THEN** the street label is shown at the bottom-center of the map, and the bottom inset the label reserves stays in force
- **Case**: `FreeDrivingStreetPillComposeTest#browseKeepsPillAtBottomForBottomRowAnchor`

#### Scenario: Street label at the bottom for top-row anchors

- **GIVEN** the phone map is in FREE_DRIVE and no route is active
- **WHEN** the active follow anchor preset is in the top row
- **THEN** the street label is shown at the bottom-center of the map
- **Case**: `FreeDrivingStreetPillComposeTest#pillStaysAtBottomForTopRowAnchors`

#### Scenario: Street label clears the status bar/camera area on the phone

- **GIVEN** the phone map is in FREE_DRIVE and no route is active
- **WHEN** the active follow anchor preset is in the bottom row and a road with a name or ref is found at the GPS position
- **THEN** the top-center street label is positioned below the system status-bar/camera safe inset (edge-to-edge screen), so the pill never overlaps the front camera or status bar
- **Case**: `FreeDrivingStreetPillComposeTest#topPillKeepsMarginBelowZeroInsets`

#### Scenario: Street label updates on street change

- **GIVEN** the phone map is visible and no route is active
- **WHEN** the vehicle moves onto a different road
- **THEN** the street label updates to the new road
- **Case**: `MapCanvasViewModelFreeDrivingStatusTest#streetChangePublishesNewRoad`

#### Scenario: No label when no road found

- **GIVEN** the phone map is visible and no route is active
- **WHEN** no road with a name or ref is found at the GPS position
- **THEN** no street label is shown
- **Case**: `FreeDrivingStreetPillComposeTest#noPillWhenNoRoadText`

#### Scenario: Street label hidden during navigation

- **GIVEN** an active navigation session
- **WHEN** the phone map is visible
- **THEN** the free-driving street label is not shown (the navigation road-info row is used instead)
- **Case**: none — the band composes the pill only while `!navState.isNavigating`
  (`app/src/main/java/com/naviveylin/ui/map/MapCanvasScreenChromeBand.kt:340`), and no case composes that band: the
  pill's visibility is measured through `FreeDrivingStreetPillComposeTest`, which composes the pill directly

### Requirement: One free-driving road/speed status feeds every surface and the notification
The system SHALL resolve the free-driving road (ref, name) and the current speed once per fix and publish it as one free-driving status that the on-screen label, the car's free-driving label and the ongoing notification all read.

#### Scenario: Phone label and shade show the same road
- **WHEN** free driving is active on the phone and a fix resolves a road
- **THEN** the phone's street label and the ongoing notification both show that road's ref and name

#### Scenario: Car publishes its own resolution into the same status
- **WHEN** free driving is active on the car with no phone surface in the mode
- **THEN** the car's resolved road and speed are the ones the notification shows

#### Scenario: One lookup per fix, not one per consumer
- **WHEN** a fix arrives while free driving is active
- **THEN** the road at that position is resolved once for the mode
- **AND** the notification does not trigger a road lookup of its own

#### Scenario: Status is empty before the first fix
- **WHEN** free driving is entered and no fix has been processed
- **THEN** the status carries no road and no speed
- **AND** neither the label nor the notification shows a road from an earlier session

#### Scenario: Status clears when the road is lost
- **WHEN** a fix resolves no road at the current position
- **THEN** the status carries no road
- **AND** the label disappears instead of keeping the previous street
