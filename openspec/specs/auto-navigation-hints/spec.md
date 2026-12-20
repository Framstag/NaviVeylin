# auto-navigation-hints Specification

## Purpose
Keeps turn-by-turn guidance visible on the car screen when the driver is not looking at
the navigation view: the app participates in the host's turn-by-turn notification
contract so the host can render the current manoeuvre in the rail widget at the bottom
of the car screen, and it publishes trip metadata so the vehicle cluster and heads-up
display can show the same guidance. Covers both Android Auto (projection) and Android
Automotive OS head units.

## Requirements

### Requirement: Turn-by-turn notification contract while navigating

While NAVIGATION mode is active, the ongoing navigation notification SHALL satisfy the
car host's turn-by-turn (TBT) contract: it SHALL be ongoing, SHALL carry the
`Notification.CATEGORY_NAVIGATION` category, and SHALL be extended with
`androidx.car.app.notification.CarAppExtender` — even when the extender overrides no
property — because a connected host only recognizes a TBT notification when it is
extended. The navigation session SHALL have declared itself as the active navigation
app (`NavigationManager.navigationStarted`) before hints are posted.

#### Scenario: Navigation notification is extended

- **WHEN** navigation is active and the ongoing notification is posted or updated
- **THEN** the notification is ongoing, has category `CATEGORY_NAVIGATION` and is
  extended with a `CarAppExtender` (verified through the published notification)

#### Scenario: Active navigation app is declared before hints

- **WHEN** navigation starts and hint data becomes available
- **THEN** the host has already been told the app is navigating, so the TBT
  notification is eligible for car rendering

#### Scenario: No hint contract outside navigation

- **WHEN** navigation is not active (browse mode or free driving)
- **THEN** no TBT notification is offered to the car host

### Requirement: Turn hints in the car rail widget

While navigation is active and the app is not showing routing information in its
navigation template, the host SHALL be able to render the current manoeuvre in the rail
widget at the bottom of the car screen, and the app SHALL keep that content current as
the drive progresses.

#### Scenario: Rail widget shows the current maneuver

- **WHEN** navigation is active and the driver switches to another car app
- **THEN** the rail widget can show the current manoeuvre with its direction and
  distance

#### Scenario: Rail widget content follows the drive

- **WHEN** the distance to the next manoeuvre or the manoeuvre itself changes
- **THEN** the notification is updated so the rail widget shows the new values

#### Scenario: No car hints while the routing card is shown

- **WHEN** the app displays routing information in its navigation view
- **THEN** the host suppresses TBT hints (the navigation view already shows the
  manoeuvre), and the app does not treat the suppressed hint as an error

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

### Requirement: End navigation from the car hint

The car hint SHALL offer an action that ends navigation, identified by a drawable icon,
and invoking it from the rail widget SHALL end the navigation session the same way the
on-screen and phone stop actions do.

#### Scenario: Stop action offered in the car hint

- **WHEN** the car hint is rendered while navigating
- **THEN** it carries an end-navigation action with a valid drawable icon

#### Scenario: Stop action ends navigation

- **WHEN** the driver invokes the end-navigation action on the car hint
- **THEN** navigation ends and the hint is withdrawn

### Requirement: Notification importance per surface

The phone notification channel SHALL keep low importance (silent, no badge, no
heads-up notification). On Android Automotive OS the hint SHALL use a notification
channel of `IMPORTANCE_DEFAULT` or above, because the platform does not represent
foreground-service notifications with importance `LOW` or below at all, regardless of
category. The app SHALL NOT request heads-up notifications for turn hints: hints are
rail-widget content, and repeated heads-up notifications distract the driver.

#### Scenario: Phone stays silent

- **WHEN** the ongoing notification is posted on a phone
- **THEN** its channel importance is low and no sound or badge is produced

#### Scenario: Automotive represents the hint

- **WHEN** the ongoing notification is posted on Android Automotive OS
- **THEN** it uses a channel with importance `IMPORTANCE_DEFAULT` or above, so the car
  surface represents it

#### Scenario: No heads-up notification for turn hints

- **WHEN** the hint is updated during a drive
- **THEN** no heads-up notification is triggered (importance is never raised to
  `IMPORTANCE_HIGH` and updates alert at most once)

### Requirement: No car surface for free driving

Free driving SHALL remain phone-only: the system SHALL NOT expect a rail-widget hint,
a TBT notification, or trip metadata while free driving, because the app is not the
active navigation app and `NavigationManager.updateTrip` rejects calls issued without
`navigationStarted`. This platform constraint SHALL be documented in
`guidelines/UI.md` next to the cross-surface parity rule.

#### Scenario: Free driving produces no car hint

- **WHEN** free driving is active and the driver switches to another car app
- **THEN** no rail-widget hint and no trip metadata are offered to the host

#### Scenario: Deviation is documented

- **WHEN** the change is complete
- **THEN** `guidelines/UI.md` states that the ongoing notification reaches the car only
  as a turn-by-turn hint while navigating, and that free driving stays phone-only

### Requirement: Trip metadata for cluster and heads-up display

While navigating, the app SHALL publish trip metadata to the car host through
`NavigationManager.updateTrip`: the current step (manoeuvre direction, cue, road), the
step's travel estimate (remaining distance, arrival time, remaining time) and the
destination. While the route is recalculating it SHALL publish a loading trip without
step data. It SHALL stop publishing when navigation ends or the host requests
navigation stop, and it SHALL never publish after the navigation session has ended.

#### Scenario: Trip published during navigation

- **WHEN** navigation is active and the host is connected
- **THEN** the host receives a trip whose first step matches the current maneuver with
  the same distance shown on screen

#### Scenario: Trip updates on progress

- **WHEN** the remaining distance, remaining time or current maneuver changes
- **THEN** the published trip is updated with the new values

#### Scenario: Loading trip while recalculating

- **WHEN** the route is recalculated during navigation
- **THEN** the published trip reports a loading state and carries no step data

#### Scenario: Publishing stops with navigation

- **WHEN** navigation ends or the host requests navigation stop
- **THEN** no further trip updates are published

### Requirement: Trip publishing cadence

The app SHALL publish trip metadata only when a displayed value changes (maneuver,
rounded distance, remaining time, or loading state) and SHALL NOT publish on every
position fix, so the host is not flooded at the position update rate.

#### Scenario: Unchanged values are not republished

- **WHEN** a position fix arrives without changing any displayed value
- **THEN** no trip update is sent to the host

#### Scenario: Changed distance is republished

- **WHEN** the rounded distance or remaining time changes
- **THEN** exactly one trip update is sent

### Requirement: Hint teardown without host connection

Cleaning up the car session mid-navigation SHALL NOT throw and SHALL NOT leave hint
publication running: the session SHALL stop trip updates and withdraw hint ownership
best-effort when the host connection is already gone.

#### Scenario: Session destroyed mid-navigation

- **WHEN** the car session is destroyed while navigation is active
- **THEN** cleanup completes without an exception and no further trip updates or hint
  updates are attempted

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
