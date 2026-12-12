# Delta — the car's instruction cue carries the whole instruction

## ADDED Requirements

### Requirement: The instruction cue carries the whole instruction

The routing card draws a step's cue and may omit its road field, so the cue SHALL carry the whole instruction: the
manoeuvre's wording followed by the thing it leads onto, worded by the same `:core` function that words the phone's two
lines. For a motorway enter, change or leave carrying a signposted destination the cue SHALL name it. The road field
SHALL still carry that target, for vehicle clusters and heads-up displays.

#### Scenario: The current motorway step's cue carries the destination

- **WHEN** the current step is a motorway change onto the A8 whose signposted destination is "München"
- **THEN** the step's cue SHALL read "Keep right onto A8 towards München" in English, "Rechts halten auf A8 Richtung
  München" in German
- **Case**: `auto: NavigationTemplateMapperTest` "the current motorway step's cue carries the destination"

#### Scenario: A motorway leave's cue carries the destination

- **WHEN** the current step leaves a motorway, names no street, and carries the destination "Essen-Zentrum"
- **THEN** the step's cue SHALL read "Leave motorway towards Essen-Zentrum"
- **AND** its road SHALL read "towards Essen-Zentrum"
- **Case**: `auto: NavigationTemplateMapperTest` "a motorway leave's cue carries the destination"

#### Scenario: The next step carries its own destination

- **WHEN** the following manoeuvre is a motorway change carrying a different signposted destination
- **THEN** the panel's next step SHALL carry that step's own destination in its cue
- **AND** it SHALL NOT repeat the current step's
- **Case**: `auto: NavigationTemplateMapperTest` "the next motorway step's cue carries its own destination"

#### Scenario: A motorway step without a destination record

- **WHEN** a motorway step carries no destination record
- **THEN** its cue SHALL be the manoeuvre wording and the thing it leads onto, with no destination clause: the
  motorway it names, else the street it names
- **Case**: `auto: NavigationTemplateMapperTest` "a motorway step without a destination keeps the bare reference"

#### Scenario: The road field still carries the target

- **WHEN** a step is built for any host, the routing card or a cluster
- **THEN** its road field SHALL be the thing the manoeuvre leads onto, with the signposted destination where the
  manoeuvre carries one
- **AND** a step that leads onto nothing SHALL carry no road field rather than a dangling clause
- **Case**: `auto: NavigationTemplateMapperTest` "a motorway change's road still names the target"

#### Scenario: A plain turn's cue is the phone's two lines joined

- **WHEN** the current step turns left onto Main St
- **THEN** the cue SHALL read "Turn left into Main St" and the road SHALL read "Main St"
- **AND** the cue SHALL be the two strings the phone draws, joined
- **Case**: `auto: NavigationTemplateMapperTest` "stepForInstruction_setsManeuverRoadAndCue"

#### Scenario: A step that names nothing keeps the manoeuvre alone

- **WHEN** the current step turns right and names no street
- **THEN** the cue SHALL read "Turn right" and no road field SHALL be set
- **Case**: `auto: NavigationTemplateMapperTest` "stepForInstruction_hidesBlankStreet"

## MODIFIED Requirements

### Requirement: A roundabout exit is identified by its ordinal

For a roundabout exit carrying a known ordinal the system SHALL present both identifications: the
number-bearing roundabout maneuver type with that ordinal set on it, and the app's own numbered glyph. For a
roundabout exit with no known ordinal the system SHALL use the maneuver type without a number and the app's
glyph. The system SHALL NOT present a number-bearing type without a number.

#### Scenario: A known ordinal selects the number-bearing type

- **WHEN** a roundabout exit maneuver carries exit ordinal 3
- **THEN** the host maneuver SHALL be of a number-bearing roundabout type
- **AND** it SHALL carry the ordinal to the host
- **Case**: `auto: NavigationTemplateMapperTest` "a known exit ordinal selects a number-bearing maneuver type"

#### Scenario: Both identifications are presented

- **WHEN** a roundabout exit maneuver carries exit ordinal 3
- **THEN** the number-bearing type SHALL carry the ordinal
- **AND** the app's numbered glyph SHALL also be supplied for that maneuver
- **AND** neither identification SHALL be withheld on the assumption that the host draws the other
- **Case**: `auto: NavigationTemplateMapperTest` "a roundabout exit asks the host for the number as well as our icon"

#### Scenario: An unknown ordinal falls back without throwing

- **WHEN** a roundabout exit maneuver carries no ordinal
- **THEN** building the step SHALL succeed
- **AND** the maneuver SHALL be of the roundabout type that carries no number
- **Case**: `auto: NavigationTemplateMapperTest` "an unknown exit ordinal builds a step instead of throwing"

#### Scenario: Circulation direction selects the clockwise or counter-clockwise type

- **WHEN** a roundabout exit maneuver carries a counter-clockwise circulation direction
- **THEN** the maneuver type SHALL be the counter-clockwise one
- **AND** it SHALL NOT be the clockwise one
- **Case**: `auto: NavigationTemplateMapperTest` "a counter-clockwise roundabout uses the counter-clockwise type"

#### Scenario: The cue text stays at parity with the phone

- **WHEN** the host draws its own numbered roundabout glyph for a roundabout exit
- **THEN** the step's cue text SHALL be the phone's instruction for that exit — the manoeuvre wording with the street
  it names, which the phone draws as its two lines
- **AND** only the glyph source SHALL differ between the variants
- **Case**: `auto: NavigationTemplateMapperTest` "the host-numbered roundabout keeps the shared cue text"

## REMOVED Requirements

### Requirement: The target street carries the signposted destination

**Reason**: The requirement made `Step.road` the carrier of the signposted destination, and the host is free not to
draw that field — androidx.car.app 1.7.0 documents it as *"primarily used for vehicle cluster and heads-up displays and
may not appear in the navigation template"*, and the Navigation template design guide lists the routing card's contents
as icon, distance and cue text. On the projection host the destination therefore reached no text the driver reads,
which is the defect this change fixes.

**Migration**: The destination is carried by the cue (requirement "The instruction cue carries the whole instruction",
added above); the road field keeps the same value it had, for clusters and heads-up displays. Every scenario of the
removed requirement has a counterpart in the added one, with the cue as the reading surface.
