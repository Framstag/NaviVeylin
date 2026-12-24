# Delta — the car instruction repeats the manoeuvre its icon already draws

## MODIFIED Requirements

### Requirement: Next turn maneuver in host instruction panel

The system SHALL render the next turn instruction in the host-rendered navigation instruction panel of the `NavigationTemplate`, showing a turn-type icon, the distance to the turn and the target street name, and SHALL update it as navigation progresses. The cue SHALL carry the car's compact wording (the target and any passing clause), never the direction or roundabout exit ordinal the icon draws; a roundabout exit naming no target SHALL keep its short wording.

#### Scenario: Maneuver shown during navigation

- **WHEN** navigation is active and next-turn data is available
- **THEN** the host instruction panel shows a maneuver with the next turn's type icon, distance and target street name

- **Case**: `auto: NavigationTemplateMapperTest` "stepForInstruction_setsManeuverRoadAndCue"

#### Scenario: Maneuver updates on approach

- **WHEN** the vehicle approaches the next turn and the next-turn data changes
- **THEN** the host maneuver updates to the new turn instruction

- **Case**: `auto: NavigationTripTest` "cadencePublishesOnManeuverChange"

#### Scenario: Distance counts down to the maneuver

- **WHEN** navigation is active, the vehicle is moving and the next maneuver is still ahead on the route
- **THEN** the shown distance decreases as the vehicle approaches
- **AND** it SHALL NOT show 0 m while the maneuver node is still ahead of the vehicle
- **AND** when the shown distance is 0 m, the maneuver SHALL be the one the vehicle is turning into or already passing

- **Case**: `auto: NavigationManagerControllerTripTest` "changedRoundedDistanceIsRepublished"

#### Scenario: Distance correct after reroute

- **WHEN** a reroute replaces the route while the vehicle is off the old route
- **THEN** the instruction panel shows the new route's next maneuver with a non-zero remaining distance when that maneuver is still ahead
- **AND** it SHALL NOT carry over the previous route's maneuver or a frozen 0 m distance

- **Case**: `auto: NavigationTripTest` "guidanceAfterAFailedRerouteIsNotALoadingTrip"

#### Scenario: No staled instruction when reroute suppressed

- **WHEN** the vehicle is off the planned route, a reroute would be required but is suppressed (cooldown, poor accuracy, tunnel guard)
- **THEN** the instruction panel SHALL NOT keep displaying the previous maneuver with its last distance
- **AND** it SHALL either show a current, up-to-date instruction or clear the maneuver until valid data is available

- **Case**: `auto: NavigationTemplateMapperTest` "aCalculationInFlightLeavesThePanelInTheOffRouteState"

#### Scenario: No maneuver when not navigating

- **WHEN** navigation is not active
- **THEN** the host instruction panel shows no maneuver

- **Case**: `auto: NavigationTripTest` "noTripWhenNotNavigating"

#### Scenario: A roundabout exit maneuver carries the exit number

- **WHEN** navigation is active and the next maneuver is a roundabout exit carrying an ordinal
- **THEN** the host panel's maneuver SHALL identify that exit by its ordinal
- **AND** the cue SHALL carry only the exit's target when one is named, or `Exit 3` when it names no target
- **Case**: `auto: NavigationTemplateMapperTest` "a roundabout exit maneuver carries the exit number"

## ADDED Requirements

### Requirement: The car step keeps only what its icon cannot say

The car's instruction cue, rail-widget primary title and route-description row text SHALL carry only what
the manoeuvre icon cannot draw: the target (street, motorway reference, or a signposted destination as
`A8 → München`) and the passing clause. They SHALL NOT repeat the direction or roundabout exit ordinal the
icon draws. A manoeuvre naming no target SHALL keep its short wording (`Exit 3`). The phone surfaces and
`ManoeuvreLabels` SHALL stay unchanged.

#### Scenario: A turn cue keeps only its target

- **WHEN** the next step is a left turn onto `Hauptstraße`
- **THEN** the instruction cue SHALL read `Hauptstraße`, not `Turn left into Hauptstraße`
- **Case**: `auto: NavigationTemplateMapperTest` "the car cue keeps only the target street the icon cannot draw"

#### Scenario: A motorway destination uses an arrow

- **WHEN** the next step is a motorway change onto the A8 signposted `München`
- **THEN** the cue and the road SHALL read `A8 → München`
- **Case**: `auto: NavigationTemplateMapperTest` "the car cue writes a motorway destination with an arrow"

#### Scenario: A roundabout exit with a target drops the ordinal from the cue

- **WHEN** the next step is a roundabout exit 3 onto `Bahnhofstraße`
- **THEN** the cue SHALL read `Bahnhofstraße`
- **AND** the host maneuver SHALL still carry the exit ordinal
- **Case**: `auto: NavigationTemplateMapperTest` "the car cue drops the roundabout exit ordinal when the exit names a target"

#### Scenario: A roundabout exit with no target keeps its ordinal

- **WHEN** the next step is a roundabout exit 3 naming no target
- **THEN** the cue SHALL read `Exit 3`
- **Case**: `auto: NavigationTemplateMapperTest` "the car cue keeps the exit ordinal when the exit names no target"

#### Scenario: A route description row carries the compact cue

- **WHEN** the route description lists a left turn onto `Bahnhofstraße`
- **THEN** the row's text SHALL be `Bahnhofstraße`
- **Case**: `auto: RouteDescriptionScreenTest` "a route description row words the car-compact cue"

#### Scenario: A passing clause joins the compact cue

- **WHEN** a left turn onto `Hauptstraße` passes `Bahnhof`
- **THEN** the car cue SHALL read `Hauptstraße pass Bahnhof`
- **Case**: `app: GuidancePlaceHintTest` "aTurnNamesThePlaceItPasses"
