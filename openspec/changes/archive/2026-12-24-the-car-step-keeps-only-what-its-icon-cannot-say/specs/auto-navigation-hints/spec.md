# Delta — the car instruction repeats the manoeuvre its icon already draws

## MODIFIED Requirements

### Requirement: Car hint content

The car hint SHALL show the car-compact wording as primary text, the distance and a known arrival time as
secondary text, and the manoeuvre direction as a large icon. When no arrival time is known the secondary
text SHALL be the distance alone. For a roundabout exit the large icon SHALL carry the exit ordinal. The
wording SHALL come from `CarCompactLabels`, not the phone wording; the phone notification keeps its own
roles.

#### Scenario: Instruction is the primary car text

- **WHEN** a next manoeuvre is available while navigating
- **THEN** the car hint's primary text is the car-compact instruction (the target, or the short wording
  when the manoeuvre names no target)
- **Case**: `app: CarHintContentTest` "instructionIsThePrimaryCarText"

#### Scenario: The car notification title carries the compact cue

- **WHEN** the car notification is built for a navigating state whose next step is a left turn onto the
  street `Hauptstrasse`
- **THEN** the car extender's title is the car-compact cue `Hauptstrasse`, not the phone wording `Turn left`
- **Case**: `app: NavigationNotificationBuilderTest` "carContentUsesCarTextRolesAndManeuverIcon"

#### Scenario: Distance and arrival time as secondary text

- **WHEN** the car hint is rendered while navigating
- **THEN** its secondary text contains the distance to the manoeuvre and a known arrival time
- **AND** when no arrival time is known it SHALL be the distance alone, omitting `--:--`
- **Case**: `app: CarHintContentTest` "theSecondaryTextOmitsAnUnknownArrivalTime"

#### Scenario: Maneuver direction as large icon

- **WHEN** the car hint is rendered while navigating
- **THEN** a large icon shows the manoeuvre direction (turn arrow)
- **Case**: `app: CarHintContentTest` "instructionIsThePrimaryCarText"

#### Scenario: A roundabout exit hint icon shows the exit number

- **WHEN** the car hint is rendered for a roundabout exit carrying an ordinal
- **THEN** its large icon SHALL carry that exit's ordinal
- **AND** the primary title SHALL carry only the exit's target when one is named, or `Exit 3` when it
  names no target
- **Case**: `app: NavigationNotificationBuilderTest` "the car hint icon shows the roundabout exit number"

#### Scenario: A roundabout exit hint without an ordinal

- **WHEN** the car hint is rendered for a roundabout exit with no ordinal
- **THEN** its large icon SHALL be the plain roundabout leave arrow it showed before the number existed
- **Case**: `app: NavigationNotificationBuilderTest` "a car hint for a roundabout exit without an ordinal keeps the plain arrow"

#### Scenario: Neutral hint without a maneuver

- **WHEN** navigation is active but no next manoeuvre is available (for example while
  rerouting or before the first instruction)
- **THEN** the car hint shows neutral navigation text instead of a manoeuvre and does not crash
- **Case**: `app: CarHintContentTest` "neutralHintWhenInstructionsListHasNoCurrentEntry"

### Requirement: An instruction names what the manoeuvre passes

A route instruction SHALL carry the object the manoeuvre passes, resolved once from the route's own geometry
(`passedPlaceFrom`), and every surface SHALL render that field. The phone's third line SHALL word it through
`ManoeuvreLabels.passing`, the car's cue through `CarCompactLabels.passing` (`pass <place>`, German
`an <place> vorbei`). A manoeuvre passing nothing SHALL carry no clause.

#### Scenario: A turn that passes a named place

- **WHEN** a manoeuvre's geometry passes an object with a name
- **THEN** the instruction carries that name
- **AND** the phone's line and the car's cue render it, each in its own variant's wording
- **Case**: `app: GuidancePlaceHintTest#aTurnNamesThePlaceItPasses`

#### Scenario: A turn that passes nothing

- **WHEN** the manoeuvre passes no named object
- **THEN** the instruction carries no clause for it
- **AND** the surfaces render the manoeuvre alone
- **Case**: `app: GuidancePlaceHintTest#aTurnPassingNothingCarriesNoClause`

## REMOVED Requirements

### Requirement: The car hint names the signposted destination

**Reason**: The destination moved from the car hint's secondary text into its car-compact primary title,
which the added requirement "The car hint carries the signposted destination in its compact title" states.

**Migration**: The destination is carried by the primary title; the secondary text keeps only the distance
and a known arrival time.

## ADDED Requirements

### Requirement: The car hint carries the signposted destination in its compact title

The car hint's primary title SHALL carry the signposted destination of a motorway enter, change or leave
that carries one, in car-compact wording: `A8 → München` beside the target, or `→ Essen-Zentrum` when the
manoeuvre names no other target. Its secondary text SHALL carry only the distance and a known arrival time.
A motorway manoeuvre with no destination record SHALL name its target (`A8`) in the title.

#### Scenario: A motorway change's title carries the destination

- **WHEN** the manoeuvre ahead is a motorway change onto the A8 whose signposted destination is "München"
- **THEN** the car hint's title SHALL be `A8 → München`
- **AND** its secondary text SHALL be `450 m · 14:32`
- **Case**: `app: CarHintContentTest` "aMotorwayChangesTitleCarriesTheSignpostedDestination"

#### Scenario: A motorway leave's title carries the destination

- **WHEN** the manoeuvre ahead leaves a motorway, names no street, and carries the destination "Essen-Zentrum"
- **THEN** the car hint's title SHALL be `→ Essen-Zentrum`
- **AND** its secondary text SHALL be `450 m · 14:32`
- **Case**: `app: CarHintContentTest` "aMotorwayLeavesTitleCarriesTheSignpostedDestination"

#### Scenario: A motorway change without a destination names its motorway reference

- **WHEN** the manoeuvre ahead is a motorway change carrying no destination record
- **THEN** the car hint's title SHALL be `A8` and its secondary text `450 m · 14:32`
- **Case**: `app: CarHintContentTest` "aMotorwayChangeWithoutADestinationNamesTheMotorwayReference"

#### Scenario: A motorway destination title uses a plain arrow

- **WHEN** the manoeuvre ahead is a motorway change onto the A8 signposted "München"
- **THEN** the title SHALL read `A8 → München` with a plain Unicode arrow
- **Case**: `app: CarHintContentTest` "aMotorwayDestinationIsWordedInThePrimaryTitleWithAnArrow"
