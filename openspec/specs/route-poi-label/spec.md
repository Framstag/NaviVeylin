# route-poi-label Specification

## Purpose

Marks the named place the route passes on the map itself, as a temporary label anchored at its position, so
the driver sees where the place is instead of reading it beside the distance to a turn. Shared selection and
window in `:core`, drawn by each surface's own map overlay.

## Requirements

### Requirement: The route POI label names the next named place ahead

While navigating, the system SHALL select the route's next named POI whose along-route position lies ahead
of the vehicle and draw that name as the route POI label. A route with no named POI ahead SHALL draw no
label. A POI the vehicle has already passed SHALL NOT be selected again.

#### Scenario: The next named POI ahead is selected

- **WHEN** navigation is active and the route publishes two named POIs ahead of the vehicle
- **THEN** the selected label name SHALL be the nearer of the two
- **Case**: `core: RoutePoiLabelTest` "the next named POI ahead is selected"

#### Scenario: No named POI ahead draws nothing

- **WHEN** the route publishes no named POI ahead of the vehicle
- **THEN** no route POI label SHALL be shown
- **Case**: `core: RoutePoiLabelTest` "no named POI ahead yields no label"

#### Scenario: A passed POI is never selected

- **WHEN** the vehicle's along-route position is at or beyond a POI's along-route position
- **THEN** that POI SHALL NOT be selected, and the label SHALL show the next named POI ahead or nothing
- **Case**: `core: RoutePoiLabelTest` "a passed POI is never selected"

### Requirement: The route POI label shows only in the last ten seconds before passing

The label SHALL be visible only while the estimated remaining time to the POI is at most 10 s, computed
from the remaining distance and the live GPS speed, falling back to the leg's planned speed
(`legDistance / legTime`) when the speed is unknown or below 5 km/h. The label SHALL be hidden as soon as
the vehicle has passed the POI, and while off route, rerouting or not navigating.

#### Scenario: The label shows within the window

- **WHEN** the vehicle is 100 m before the POI at 50 km/h
- **THEN** the route POI label SHALL be visible
- **Case**: `core: RoutePoiLabelTest` "the label shows within ten seconds of the POI"

#### Scenario: The label is hidden before the window

- **WHEN** the vehicle is 500 m before the POI at 50 km/h
- **THEN** the route POI label SHALL be hidden
- **Case**: `core: RoutePoiLabelTest` "the label is hidden before the window"

#### Scenario: A stationary vehicle falls back to the planned speed

- **WHEN** the vehicle is standing still (speed 0 or unknown) and the leg is 20 s planned before the POI
- **THEN** the label SHALL stay hidden; at 5 s planned it SHALL be visible
- **Case**: `core: RoutePoiLabelTest` "a stop falls back to the planned leg speed"

#### Scenario: The label hides once the vehicle has passed

- **WHEN** the vehicle's along-route position reaches the POI's along-route position
- **THEN** the route POI label SHALL be hidden and SHALL NOT reappear for that POI
- **Case**: `core: RoutePoiLabelTest` "the label hides once the vehicle has passed"

#### Scenario: No label off route or while rerouting

- **WHEN** navigation is off route, rerouting or inactive
- **THEN** no route POI label SHALL be shown
- **Case**: `core: RoutePoiLabelTest` "no label while off route or rerouting"

### Requirement: Both variants draw the route POI label on the map

Phone and Android Auto SHALL draw the label as a non-interactive, name-only pill anchored at the POI's map
position, offset above the anchor, using the same selected name and the same window. Each surface SHALL
hide the label when its anchor projects outside its visible map band (the phone's map area, the car's
stable area). Only the layout container differs between the variants.

#### Scenario: The phone draws the label at the POI position

- **WHEN** the label is visible on the phone and the POI projects inside the map area
- **THEN** the phone SHALL draw a name-only pill above the projected anchor
- **Case**: `app: RoutePoiLabelOverlayTest` "the label is drawn at the POI position on the phone map"

#### Scenario: The car draws the label at the POI position

- **WHEN** the label is visible on the car and the POI projects inside the stable area
- **THEN** the car surface SHALL draw a name-only pill above the projected anchor
- **Case**: `auto: RoutePoiLabelTest` "the label is drawn at the POI position on the car surface"

#### Scenario: The label hides outside the visible map band

- **WHEN** the POI projects outside the phone's map area or the car's stable area
- **THEN** that surface SHALL draw no label
- **Case**: `app: RoutePoiLabelOverlayTest` "the label hides when its anchor leaves the map area"
- **Case**: `auto: RoutePoiLabelTest` "the label hides when its anchor leaves the stable band"

#### Scenario: The car label draws without per-frame allocation

- **WHEN** the car surface draws the label across consecutive frames
- **THEN** the draw path SHALL reuse its paint and measurement objects instead of allocating per frame
- **Case**: `auto: RoutePoiLabelTest` "label drawings reuse their draw objects"

### Requirement: No instruction surface carries the passing place

The car's current-step cue, next-step row, rail-widget hint and the phone's instruction card SHALL NOT
carry a passing place clause; the place SHALL appear only as the route POI map label. The manoeuvre's
text SHALL be the manoeuvre alone (its target and signposted destination where the compact wording has
them).

#### Scenario: The car cue carries no passing clause

- **WHEN** the current step's leg passes a named place
- **THEN** the car cue SHALL carry only the compact target, with no `pass` clause
- **Case**: `auto: NavigationTemplateMapperTest` "the car cue carries no passing clause"

#### Scenario: The phone instruction card carries no passing line

- **WHEN** the current step's leg passes a named place
- **THEN** the phone instruction card SHALL show no passing line
- **Case**: `app: NextTurnOverlayTest` "the card carries no passing line"

#### Scenario: The rail-widget hint carries no passing clause

- **WHEN** the rail-widget hint is built while the leg passes a named place
- **THEN** its primary text SHALL carry no passing clause
- **Case**: `app: CarHintContentTest` "the hint carries no passing clause"
