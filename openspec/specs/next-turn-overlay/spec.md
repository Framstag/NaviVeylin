# next-turn-overlay Specification

## Purpose

Shows the next manoeuvre during active navigation — turn type icon, distance, street name, and a "next next" hint for close-following turns.

## Requirements

### Requirement: Next turn overlay visible during navigation
When navigation is active, a next-turn overlay SHALL be displayed on the map showing the upcoming manoeuvre.

#### Scenario: Overlay shows on navigation start
- **WHEN** navigation starts
- **THEN** a next-turn overlay SHALL appear on the map
- **AND** it SHALL show the turn type icon for the first instruction
- **AND** it SHALL show the distance to the next turn
- **AND** it SHALL show the street name to turn into

#### Scenario: Overlay updates on each instruction
- **WHEN** `NavigationListener.onNextRouteStep()` is called
- **THEN** the overlay SHALL update with the new turn type, distance, and street name

#### Scenario: Overlay hides on navigation stop
- **WHEN** navigation stops
- **THEN** the next-turn overlay SHALL be hidden

### Requirement: Turn type icon

The overlay SHALL display a visual icon representing the manoeuvre the step ahead describes (left, right,
straight, roundabout, motorway, etc.), chosen from that step's manoeuvre kind and move and never from any text.
For a roundabout exit the icon SHALL additionally identify which exit the route takes: it SHALL show the exit
ordinal on the symbol whenever the step carries one, and SHALL fall back to the plain roundabout icon when it
does not.

#### Scenario: Left turn icon

- **WHEN** the step ahead is a left turn
- **THEN** the overlay SHALL show a left-turn icon

#### Scenario: Roundabout icon

- **WHEN** the step ahead enters a roundabout
- **THEN** the overlay SHALL show a roundabout icon

#### Scenario: Roundabout exit icon carries the exit number

- **WHEN** the step ahead leaves a roundabout at exit 3
- **THEN** the overlay SHALL show a roundabout-exit icon carrying the number 3
- **AND** the number SHALL be the one the overlay's instruction text names
- **Case**: `app: NextTurnOverlayTest` "a roundabout exit icon carries the exit number"

#### Scenario: Roundabout exit without an exit number

- **WHEN** the step ahead leaves a roundabout and carries no exit ordinal
- **THEN** the overlay SHALL show the plain roundabout icon it showed before the number existed
- **Case**: `app: NextTurnOverlayTest` "a roundabout exit without an ordinal keeps the plain leave arrow"

#### Scenario: Next-next roundabout exit carries its own number

- **WHEN** the next-next hint is a roundabout exit carrying an ordinal
- **THEN** the next-next row SHALL show the exit number of *that* manoeuvre
- **AND** it SHALL NOT show the number of the next-manoeuvre row
- **Case**: `app: NextTurnOverlayTest` "the next-next roundabout exit shows its own number"

#### Scenario: A motorway change is not drawn as a plain turn

- **WHEN** the step ahead keeps left onto another motorway
- **THEN** the overlay SHALL show the motorway-change icon rather than a plain left-turn icon
- **Case**: `app: NextTurnOverlayTest` "a motorway change is drawn as a keep, not a turn"

### Requirement: Distance display
The overlay SHALL show the distance to the next manoeuvre, formatted appropriately (meters or kilometers). The distance SHALL count down as the vehicle approaches and SHALL NOT display 0 m while the manoeuvre is still ahead and the vehicle is moving, including after a reroute; after a reroute the overlay SHALL show the new route's current distance instead of the previous route's value.

#### Scenario: Distance in meters
- **WHEN** distance to next turn is less than 1000m
- **THEN** the overlay SHALL show the distance in meters (e.g., "450 m")

#### Scenario: Distance in kilometers
- **WHEN** distance to next turn is 1000m or more
- **THEN** the overlay SHALL show the distance in kilometers (e.g., "1.2 km")

#### Scenario: Distance counts down to the manoeuvre
- **WHEN** the vehicle is moving and the next manoeuvre is still ahead on the route
- **THEN** the shown distance decreases as the vehicle approaches
- **AND** it SHALL NOT show 0 m while the manoeuvre node is still ahead of the vehicle
- **AND** when the shown distance is 0 m, the manoeuvre SHALL be the one the vehicle is turning into or already passing

#### Scenario: Distance reset after reroute
- **WHEN** a reroute replaces the route while navigation is active
- **THEN** the overlay shows the new route's next manoeuvre with its own distance
- **AND** the previous route's distance and manoeuvre SHALL NOT persist on the overlay

#### Scenario: Distance not frozen when reroute suppressed
- **WHEN** the vehicle is off the planned route, a reroute would be required but is suppressed, and no fresh instruction data arrives
- **THEN** the overlay SHALL NOT keep a stale distance for a manoeuvre the vehicle has passed or cannot reach
- **AND** it SHALL either show an up-to-date instruction or clear the distance until valid data is available

### Requirement: "Next next" hint

When a following manoeuvre is within 200 m of the manoeuvre the overlay announces, the overlay SHALL show a second row with the next-next turn hint, built from the following manoeuvre the native step builder publishes in that step's nested `nextNext` — never from a facts-only route node and never re-derived by the surface.

#### Scenario: Next next shown

- **WHEN** live guidance publishes a manoeuvre whose nested step is a following manoeuvre within 200 m of it
- **THEN** the overlay SHALL display a second row with that manoeuvre's icon and localized short description
- **Case**: `core: ManoeuvreAnnouncementTest` "the published step's own hint is announced unchanged"

#### Scenario: Next next hidden

- **WHEN** the published step carries no nested following manoeuvre
- **THEN** the overlay SHALL NOT show a second row
- **Case**: `core: ManoeuvreAnnouncementTest` "a step without a following manoeuvre announces no hint"

#### Scenario: A facts-only node is never the hint

- **WHEN** the published step ahead is followed by a described route node (a name, a way type) before a manoeuvre
- **THEN** neither the published step nor its nested hint SHALL be that node
- **AND** its stated distance SHALL be the gap between the two manoeuvres
- **Case**: `libosmscout: RouteStepModelTest` "The step ahead is the next manoeuvre, not the next described node"

#### Scenario: A roundabout exit is announced before the ring is entered

- **WHEN** the manoeuvre the overlay announces is a roundabout entry and the route leaves that roundabout at the next manoeuvre, within 200 m
- **THEN** the second row SHALL show the roundabout leave with the exit ordinal the route takes
- **AND** the announced row SHALL stay the entry, with its own turn type
- **Case**: `libosmscout: RouteStepModelTest` "The following manoeuvre is announced before a roundabout is entered"

### Requirement: Left-aligned layout
The next-turn overlay SHALL be aligned to the left edge of the screen (was centered).

#### Scenario: Overlay left-aligned
- **WHEN** the next-turn overlay is displayed
- **THEN** it SHALL be aligned to the left edge of the screen

### Requirement: Text wrapping
Next-turn description and next-next-turn description SHALL support line wrapping.

#### Scenario: Long description wraps
- **WHEN** the instruction description exceeds the available width
- **THEN** the text SHALL wrap to a second line
- **AND** overflow SHALL be indicated with an ellipsis

#### Scenario: Break between generic instruction and destination name
- **WHEN** the instruction description exceeds the available width
- **THEN** the line break SHALL fall between the generic instruction (e.g. "Turn left") and the actual destination name (e.g. "Hauptstrasse")
- **AND** the destination name SHALL start on its own line
- **AND** the destination name SHALL wrap independently if it still does not fit

#### Scenario: No destination name
- **WHEN** the instruction has no destination name (e.g. "Enter roundabout")
- **THEN** the full description SHALL be shown as a single wrapped line

### Requirement: No gap when lanes absent
When lane guidance is not shown, there SHALL be no visual gap between the next-turn row and the next-next-turn row.

#### Scenario: No gap without lanes
- **WHEN** lane guidance data is absent or lane hints are disabled
- **THEN** the next-turn row and next-next-turn row SHALL be adjacent without extra spacing

### Requirement: Next-next turn smaller
Next-next turn text SHALL use smaller typography than the next-turn text.

#### Scenario: Next-next smaller font
- **WHEN** the next-next hint is displayed
- **THEN** its text SHALL use a smaller font size than the next-turn instruction

#### Scenario: Next-turn instruction larger font
- **WHEN** the next-turn instruction is displayed
- **THEN** its description SHALL use a larger font size than the previous `titleMedium` style (e.g. 18sp)

#### Scenario: Next-turn distance larger font
- **WHEN** the next-turn distance is displayed
- **THEN** it SHALL use a larger font size than the previous `titleLarge` style (e.g. `headlineSmall`)

#### Scenario: Next-next instruction larger font
- **WHEN** the next-next hint is displayed
- **THEN** its description SHALL use a larger font size than the previous `bodyMedium` style (e.g. 16sp)
- **AND** it SHALL remain smaller than the next-turn instruction

### Requirement: Driver-seat readable font sizes
The next-turn overlay text SHALL be large enough to read from the driver seat: the distance SHALL render at 32sp or larger bold, the description/destination at 22sp or larger, and the next-next hint at 20sp or larger (still smaller than the primary instruction). This supersedes the earlier size progression (24sp distance / 18sp description / 16sp next-next).

#### Scenario: Distance at least 32sp
- **WHEN** the next-turn distance is displayed
- **THEN** it uses a font size of 32sp or larger with bold weight

#### Scenario: Description at least 22sp
- **WHEN** the next-turn description or destination name is displayed
- **THEN** the text uses a font size of 22sp or larger

#### Scenario: Next-next at least 20sp and smaller than primary
- **WHEN** the next-next hint is displayed
- **THEN** its text uses a font size of 20sp or larger
- **AND** it remains smaller than the next-turn instruction text

#### Scenario: Turn icon at least 64dp
- **WHEN** the next-turn icon is displayed
- **THEN** the turn-type icon is at least 64dp
- **AND** the next-next icon is at least 36dp

#### Scenario: Wrapping preserved at larger sizes
- **WHEN** the instruction description exceeds the available width at the enlarged font sizes
- **THEN** the text still wraps with an ellipsis on overflow (existing wrapping behavior unchanged)

### Requirement: The second line carries the signposted destination

The next-turn overlay's second line SHALL show the thing the manoeuvre leads onto. For a motorway enter, change
or leave that carries a signposted destination, that line SHALL include the destination beside the motorway's
name or reference, or as `towards <destination>` when the manoeuvre leads onto nothing else. The line SHALL keep
the overlay's existing wrapping and ellipsis rules, and the value SHALL word the manoeuvre the way the car's
instruction text words it.

#### Scenario: A motorway change shows the signposted destination

- **WHEN** the manoeuvre ahead is a motorway change onto the A8 whose signposted destination is "München"
- **THEN** the overlay's second line SHALL read "A8 Richtung München" in German
- **AND** the first line SHALL remain the manoeuvre alone ("Rechts halten")
- **Case**: `app: NextTurnOverlayTest` "a motorway change's second line carries the signposted destination"

#### Scenario: A motorway leave shows the signposted destination

- **WHEN** the manoeuvre ahead leaves a motorway, names no street, and carries the destination "Essen-Zentrum"
- **THEN** the overlay's second line SHALL read "towards Essen-Zentrum"
- **AND** the first line SHALL remain the manoeuvre alone ("Leave motorway")
- **Case**: `app: NextTurnOverlayTest` "a motorway leave's second line carries the signposted destination"

#### Scenario: The second line is unchanged without a destination record

- **WHEN** the manoeuvre ahead is a motorway change carrying no destination record
- **THEN** the overlay's second line SHALL read the manoeuvre's target alone, with no destination clause
- **AND** that target SHALL be the motorway the step names, else its street name — the order `leadsOnto`
  uses, swapped from the `displayName ?: motorwayTo` order the line used before, so a step that names both now
  shows the motorway
- **Case**: `app: NextTurnOverlayTest` "a motorway change without a destination keeps the bare reference"

#### Scenario: The longer line stays in the overlay's own budget

- **WHEN** the second line grows by the destination clause
- **THEN** the description SHALL carry the whole clause in its one text, so nothing of the value is dropped
  before the overlay's own wrapping sees it
- **AND** the wrapping and ellipsis the description applies SHALL stay the ones it already has, untouched by
  this change — the rendered frame is what the overlay's device pixel case measures, not this unit case
- **Case**: `app: NextTurnOverlayTest` "the destination clause wraps inside the existing line limit"

### Requirement: An unpublished live distance is not a fabricated zero

The overlay SHALL show a distance to the announced manoeuvre even when the engine has not published the step's
live `remainingDistance` yet: an absent or `NaN` `remainingDistance` SHALL fall back to the step's own leg
distance — the distance to its manoeuvre the route description list already shows — rather than a fabricated
`0 m` while the manoeuvre is still ahead. A `remainingDistance` the engine has published SHALL be shown
unchanged, including a known `0.0`.

#### Scenario: An absent live distance falls back to the step's own leg distance

- **WHEN** the engine has not published the announced step's `remainingDistance`
- **THEN** the overlay SHALL show that step's own leg distance
- **AND** it SHALL NOT show `0 m` for a manoeuvre that is still ahead
- **Case**: `core: RemainingMetersTest` "an absent live distance falls back to the step's own leg distance, never 0 m"

#### Scenario: A NaN live distance falls back to the step's own leg distance

- **WHEN** the announced step's `remainingDistance` is `NaN`
- **THEN** the overlay SHALL show that step's own leg distance
- **Case**: `core: RemainingMetersTest` "a NaN live distance falls back to the step's own leg distance, never 0 m"

#### Scenario: A published live distance is shown unchanged

- **WHEN** the engine has published the announced step's `remainingDistance`
- **THEN** the overlay SHALL show that published distance
- **Case**: `core: RemainingMetersTest` "a known live remaining distance is used as published"

#### Scenario: A known zero live distance stays zero

- **WHEN** the announced step's `remainingDistance` is `0.0`
- **THEN** the overlay SHALL show `0 m`, because a known zero is the manoeuvre being at hand, not an absent value
- **Case**: `core: RemainingMetersTest` "a known zero live distance is shown as zero, not replaced by the leg distance"
