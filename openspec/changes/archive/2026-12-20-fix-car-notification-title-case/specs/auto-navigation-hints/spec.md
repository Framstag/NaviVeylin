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
