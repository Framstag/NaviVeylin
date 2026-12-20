# Android Auto Navigation View (auto/navigation-view) Specification

## Purpose

Defines the Android Auto navigation view: the host-rendered `NavigationTemplate` instruction panel (next-turn maneuver, route-description step list with next-next turns, lane guidance) plus surface-drawn current street name, with time/distance to destination and exit-anytime. Compass rose and speed-limit badge stay covered by `auto-map-layout`.

## Requirements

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

### Requirement: Current and next step in host instruction panel

The system SHALL render the next-turn instruction (current step) and the following turn (next step) in the host-rendered navigation instruction panel of the `NavigationTemplate`, showing a turn-type icon, the distance to the turn and the target street name, and SHALL update them as navigation progresses. The current-step distance SHALL NOT freeze at 0 m while the step is still ahead, including after a reroute. Each step's icon SHALL identify its own exit when that step is a roundabout exit carrying an ordinal. The next step SHALL be the following manoeuvre of the route's step list, never the next route node.

#### Scenario: Current step shown during navigation

- **WHEN** navigation is active and next-turn data is available
- **THEN** the host instruction panel shows the current step with a turn-type icon, the distance to the turn and the target street name

#### Scenario: Next-next turn shown when present

- **WHEN** the route has at least one turn after the current step
- **THEN** the host instruction panel shows the next step (next-next turn) with its own turn type and target street
- **Case**: `auto: NavigationTemplateMapperTest` "the next step is the following manoeuvre, not the next route node"

#### Scenario: Steps update on approach

- **WHEN** the vehicle approaches the next turn and the navigation data changes
- **THEN** the host instruction panel updates to the new current and next steps

#### Scenario: Step distance not frozen at zero after reroute

- **WHEN** a reroute replaced the route and the current step of the new route is still ahead
- **THEN** the current step's distance counts down normally from a non-zero value
- **AND** it SHALL NOT remain at 0 m while the vehicle is still approaching the step

#### Scenario: No step when not navigating

- **WHEN** navigation is not active
- **THEN** the host instruction panel shows no step information

#### Scenario: Distance rounded for display

- **WHEN** the distance to the current step is shown
- **THEN** it is rounded for display: exact up to 50 m, multiples of 50 m up to 1 km, one decimal km above (meters below 1 km, kilometers above)

#### Scenario: Each step carries its own exit number

- **WHEN** the current step and the next step are both roundabout exits with different ordinals
- **THEN** each step's maneuver SHALL identify its own exit
- **AND** neither SHALL show the other step's ordinal
- **Case**: `auto: NavigationTemplateMapperTest` "current and next steps carry different exit numbers"

#### Scenario: The roundabout exit is the next step before the ring is entered

- **WHEN** the current step is a roundabout entry and the route leaves that roundabout at the following manoeuvre
- **THEN** the panel's next step SHALL be that leave, carrying the exit ordinal the route takes
- **Case**: `auto: NavigationTemplateMapperTest` "the exit ordinal of the following manoeuvre is on the next step"

### Requirement: Route line on navigation map

The system SHALL draw the calculated route on the navigation map, styled by the map stylesheet's route style, and SHALL update it when the route changes.

#### Scenario: Route shown during navigation

- **WHEN** navigation is active
- **THEN** the route polyline is drawn on the map

#### Scenario: Route updates on reroute

- **WHEN** a reroute replaces the route
- **THEN** the map shows the new route polyline

#### Scenario: Route hidden when not navigating

- **WHEN** navigation is not active
- **THEN** no route polyline is drawn

### Requirement: Route description screen

The system SHALL provide a route description screen reachable from the navigation view that lists the route's remaining driving decisions — the rows the shared row policy derives from the remaining steps — from the current decision to the destination, with the current decision marked. Each row SHALL state the distance of its own leg. A listed roundabout exit SHALL identify its exit ordinal in the row's image.

#### Scenario: Route description opened from navigation view

- **WHEN** the user taps the route-description action on the navigation view while navigating
- **THEN** a route description screen opens listing all remaining instructions in route order, starting with the current step

#### Scenario: Current step highlighted

- **WHEN** the route description screen is shown
- **THEN** the current step is visually marked and the list advances as the vehicle progresses

#### Scenario: List scrollable

- **WHEN** the route has more instructions than fit on the display
- **THEN** the route description list scrolls to reveal the remaining instructions

#### Scenario: Back returns to navigation view

- **WHEN** the user presses back on the route description screen
- **THEN** the screen returns to the navigation view and navigation keeps running

#### Scenario: A roundabout exit row shows its exit number

- **WHEN** the route description screen lists a roundabout exit carrying an ordinal
- **THEN** that row's image SHALL carry that exit's number
- **AND** it SHALL NOT carry another row's number
- **Case**: `auto: RouteDescriptionScreenTest` "a roundabout exit row shows its exit number"

#### Scenario: The list is the derived decisions, not the steps

- **WHEN** the remaining route carries more published steps than driving decisions
- **THEN** the screen SHALL list one row per derived decision, the same rows the phone route list derives
- **AND** it SHALL NOT list one row per published step
- **Case**: `auto: RouteDescriptionScreenTest` "the car list has one row per derived decision"

#### Scenario: A row states its own leg

- **WHEN** a row is listed
- **THEN** its distance SHALL be that row's own leg — the run into its manoeuvre
- **AND** it SHALL NOT be the distance from the route's start
- **Case**: `auto: RouteDescriptionScreenTest` "a row's distance is its own leg"

#### Scenario: A facts-only step earns no car row

- **WHEN** a remaining step carries only informational values — a maximum speed, lanes, a way type, crossing ways, a junction or a destination
- **THEN** no row SHALL describe that step
- **AND** its leg SHALL be part of the row above it
- **Case**: `auto: RouteDescriptionScreenTest` "an informational step earns no car row"

### Requirement: Host-rendered lane guidance

The system SHALL render lane guidance in the host instruction panel when lane data is available and the lane-hints setting is enabled, showing the suggested lane or lanes for the next maneuver.

#### Scenario: Lane guidance shown

- **WHEN** navigation is active, lane data is available and lane hints are enabled
- **THEN** the host instruction panel shows lane guidance for the next maneuver with the suggested lane(s) highlighted

#### Scenario: Lane guidance hidden without data

- **WHEN** no lane data is available or lane hints are disabled
- **THEN** no lane guidance is shown in the instruction panel

### Requirement: Time and distance to destination

The system SHALL show the remaining travel time and remaining distance to the destination in the host instruction panel.

#### Scenario: ETA and distance shown

- **WHEN** navigation is active
- **THEN** the host instruction panel shows the remaining time and remaining distance to the destination, updating as the trip progresses

#### Scenario: Remaining distance rounded for display

- **WHEN** the remaining distance to the destination is shown
- **THEN** it is rounded for display: exact up to 50 m, multiples of 50 m up to 1 km, one decimal km above

### Requirement: Current street name shown during navigation

The system SHALL display the name and ref of the current street on the navigation display while navigating, taken from the route's way at the current point (not an area search) when on route, updating when the vehicle changes roads. The street name SHALL be rendered as an element of the host's routing status view — inside the travel-estimate (ETA) card via `TravelEstimate.setTripText` — and SHALL never be drawn on the map surface, regardless of the host's delivered stable/visible areas. When navigation is active but no road info is in state (off route), the street name SHALL come from the throttled bearing-aware road lookup at the GPS position.

#### Scenario: Street name displayed while driving

- **WHEN** navigation is active and current-road data is available
- **THEN** the host travel-estimate card shows the street name via `setTripText`
- **THEN** the current street name is drawn on the map surface, anchored at the bottom
- **Case**: `auto: NavigationTripTest.theStreetNameRidesTheTravelEstimateTripText`

#### Scenario: Ref shown with the street name

- **WHEN** the current street has a ref tag
- **THEN** the ETA card shows the ref together with the name (e.g. "B 1 Hauptstrasse")
- **Case**: `auto: NavigationTripTest.theRefIsShownWithTheStreetName`

#### Scenario: Street name from the route, not an area search

- **WHEN** navigation is active and the vehicle is on the planned route
- **THEN** the street name comes from the route's way at the current point
- **AND** no reverse-geocode or description lookup is performed at the GPS position
- **Case**: `none — measured on the AAOS AVD (tasks 7.2), where the route's way name is what the ETA card shows`

#### Scenario: Street name updates on street change

- **WHEN** the vehicle enters a new road during navigation
- **THEN** the ETA-card trip text updates to the new road's name
- **Case**: `auto: NavigationTripTest.theTripTextFollowsTheRoadChange`

#### Scenario: No street name when unnamed

- **WHEN** navigation is active but no street name is available
- **THEN** no trip text is set on the travel estimate
- **THEN** no street-name label is drawn
- **Case**: `auto: NavigationTripTest.noTripTextWithoutAStreetName`

#### Scenario: Street name not covered by host ETA card

- **WHEN** navigation is active, a travel estimate is shown by the host, and the current street name is displayed
- **THEN** the street name is an element of the travel-estimate card itself, so no host-rendered UI can cover it
- **THEN** the street-name label is drawn entirely above the host's ETA card region, within the area the host guarantees visible
- **Case**: `none — host chrome geometry, judged on the AAOS AVD (tasks 7.2)`

#### Scenario: Street name stays clear when host geometry is unknown

- **WHEN** navigation is active and the host has not delivered a stable area
- **THEN** the street name is still shown in the travel-estimate card, positioned by the host, with no dependence on the surface-rect geometry
- **THEN** the street-name label is still drawn within the host's visible area, not at the raw surface bottom
- **Case**: `none — host chrome geometry, judged on the AAOS AVD (tasks 7.2)`

#### Scenario: Street name in host ETA card when map area is not safe

- **WHEN** navigation is active, a travel estimate is shown by the host, and the host delivers no stable or visible area that clears the surface bottom
- **THEN** the street name is rendered inside the host's travel-estimate card via `setTripText`, and no street-name label is drawn on the map surface
- **Case**: `auto: NavigationTripTest.theStreetNameStaysInTheCardWhenTheAreaIsUnsafe`

#### Scenario: Street name on map when host area is safe

- **WHEN** navigation is active, a travel estimate is shown by the host, and the host delivers a stable or visible area that clears the surface bottom
- **THEN** the street name is still rendered in the travel-estimate card via `setTripText` and never on the map surface (a bottom-clear area does not move the street name off the card)
- **THEN** the street-name label is drawn on the map surface, anchored at the bottom and always above the ETA card region
- **Case**: `auto: NavigationTripTest.theStreetNameStaysInTheCardWithASafeArea`

#### Scenario: No street-name label on the map surface

- **WHEN** navigation is active
- **THEN** no street-name text is drawn on the map surface (the map surface carries the compass rose, the speed badge, the attribution and, while a route is being calculated, the calculation strip — and no street name)
- **Case**: `auto: CalculationStripTest.theStripIsTheSurfaceTextAndCarriesNoStreetName`

#### Scenario: Off-route street name from GPS lookup

- **WHEN** navigation is active and the vehicle is off the planned route (no road info in the navigation state)
- **THEN** the street name comes from the throttled bearing-aware road lookup at the GPS position and updates the ETA-card trip text
- **Case**: `none — measured on the AAOS AVD with a forced departure (tasks 7.2)`

#### Scenario: Street name moves to the top for the bottom-center anchor

- **WHEN** navigation is active and the routing anchor preset is bottom-center
- **THEN** the street-name label is drawn horizontally centered at the top of the view, clear of the vehicle marker
- **Case**: `none — measured on the AAOS AVD (tasks 7.2)`

### Requirement: Speed-driven auto-zoom during navigation

The system SHALL adjust the navigation map zoom with the vehicle speed while the auto-zoom setting is enabled; a manual zoom suspends auto-zoom until the vehicle crosses a speed band.

#### Scenario: Speed increases zoom out

- **WHEN** navigation is active, auto-zoom is enabled and the vehicle speeds up
- **THEN** the map zoom level adjusts to the higher speed band

#### Scenario: Speed decreases zoom in

- **WHEN** navigation is active, auto-zoom is enabled and the vehicle slows down
- **THEN** the map zoom level adjusts to the lower speed band

#### Scenario: Manual zoom suspends auto-zoom

- **WHEN** the user zooms manually during navigation
- **THEN** auto-zoom stops adjusting the zoom until the speed crosses a speed-band boundary

#### Scenario: Auto-zoom disabled by setting

- **WHEN** the auto-zoom setting is disabled
- **THEN** the navigation map zoom is not adjusted by speed

#### Scenario: Pan suspends auto-zoom

- **WHEN** the user pans the map during navigation
- **THEN** auto-zoom stops adjusting the zoom until the speed crosses a speed-band boundary

### Requirement: Leave navigation at any time

The system SHALL let the user stop active navigation from the car display at any time via the host ETA card stop button or via system back, and SHALL NOT show an explicit stop or back button in the navigation map action strip. The system SHALL NOT leave the user stranded on a navigation view with a non-functional back affordance: whenever navigation is not active, the navigation view SHALL either not be displayed or SHALL be leaveable via each visible back affordance, returning to a usable root (browse map) view.

#### Scenario: Stop navigation from car

- **WHEN** the user presses system back during navigation
- **THEN** navigation stops on the car display and the screen returns to the root menu

#### Scenario: Stop action shown on navigation map

- **WHEN** the user is navigating on the car display with a travel estimate
- **THEN** the host ETA card shows a stop action and the navigation map action strip shows no stop or back button

#### Scenario: Stop action stops navigation

- **WHEN** the user activates the stop action on the host ETA card while navigating
- **THEN** navigation stops on the car display and the screen returns to the root menu

#### Scenario: System back still leaves with the stop action shown

- **WHEN** the user is navigating and the host ETA card shows the stop action
- **THEN** pressing system back still stops navigation and returns the screen to the root menu

#### Scenario: Navigation ends while the navigation view is shown

- **WHEN** navigation becomes inactive while the navigation view is on screen
- **THEN** the navigation view exits and the browse map root becomes visible
- **AND** a back or stop affordance that was pressed during the transition leaves the view rather than doing nothing

#### Scenario: Navigation view restored with navigation already ended

- **WHEN** the session starts or is restored with the navigation view displayed and navigation is (or becomes) inactive
- **THEN** the user can always leave the view to the browse map root via each visible back affordance
- **AND** no sequence of back presses leaves the user on a navigation view with a non-functional back affordance

#### Scenario: Navigation view is not the un-leaveable session root

- **WHEN** a session is created mid-navigation and navigation subsequently ends
- **THEN** the session root remains (or becomes) a leaveable screen such as the browse map
- **AND** the navigation view, if still displayed, is always exitable back to that root

### Requirement: Smooth follow-mode scrolling during navigation

The system SHALL scroll the navigation map smoothly to follow the vehicle between GPS fixes while navigating in follow mode (no per-fix snap), using the same display extrapolation and correction easing as free driving, and SHALL keep the navigation engine fed exclusively with real fixes. The per-fix viewport commit SHALL anchor the follow render target on the displayed (eased predicted) position, never on the raw fix, so a fix never steps the map by the extrapolation lead; and the rotation SHALL be re-committed only beyond the shared heading deadband, so a sub-degree heading change does not force a full native render. Free driving SHALL observe the same two rules (parity within the car app).

#### Scenario: Map glides between fixes

- **WHEN** the vehicle moves during navigation in follow mode and GPS fixes arrive about once per second
- **THEN** the map scrolls continuously toward the predicted vehicle position between fixes
- **AND** it does not jump to the raw fix position in a single frame

#### Scenario: Fix correction eased

- **WHEN** a new GPS fix arrives while the navigation map is scrolled ahead of the true position
- **THEN** the map eases smoothly onto the fix position over approximately 200-300 ms
- **AND** the vehicle marker stays visually attached to the scrolled map

#### Scenario: Smooth follow without GPS speed

- **WHEN** the vehicle moves during navigation but the fixes carry no GPS speed
- **THEN** the map still scrolls smoothly using the speed derived from the movement between fixes

#### Scenario: Manual pan suspends smooth follow

- **WHEN** the user pans the map during navigation
- **THEN** smooth follow is suspended and the map stays where the user left it
- **AND** it resumes smoothly without a snap when the user exits pan mode

#### Scenario: Fix does not step the navigation map

- **WHEN** a GPS fix arrives during navigation while the displayed position leads the fix
- **THEN** the committed frame SHALL be centered on the anchor center of the displayed position
- **AND** the map SHALL NOT step by the lead at the commit
- **AND** free driving SHALL behave identically for the same fix stream

### Requirement: Vehicle anchor during navigation

The system SHALL keep the vehicle marker on the navigation surface during follow mode at the configured routing anchor position instead of at the screen center. The anchor is one of 15 positions on a 5×3 grid (horizontal 10/30/50/70/90% of the surface width, vertical 10/50/90% of the surface height). The default routing anchor is center/center (50% width, 50% height), which reproduces the pre-feature framing exactly. To place the marker at the anchor, the map render target SHALL be shifted so the vehicle's geographic position projects to the anchor under the current viewport rotation — in heading-up AND north-up navigation.

#### Scenario: Default anchor reproduces today's framing

- **GIVEN** the routing anchor is at its default center/center
- **WHEN** navigation is active in follow mode
- **THEN** the vehicle marker projects to the center of the navigation surface
- **AND** the map framing is identical to navigation without anchor presets

#### Scenario: Road-ahead bias via bottom anchor

- **GIVEN** the user selected the bottom-center anchor (50% width, 90% height) for routing
- **WHEN** navigation is active in follow mode
- **THEN** the vehicle marker stays at the bottom-center anchor
- **AND** more of the map ahead of the vehicle is visible than behind it

#### Scenario: Panel clearance via side anchor

- **GIVEN** the host draws its route-status/turn-instruction UI over the left part of the surface
- **GIVEN** the user selected a right-side anchor (e.g. 70% or 90% width) for routing
- **WHEN** navigation is active in follow mode
- **THEN** the vehicle marker stays clear of the host UI region
- **AND** the visible map area on the open side is used for the road ahead

#### Scenario: Marker stays on anchor during heading-up rotation

- **WHEN** navigation is active with heading-up orientation and the vehicle bearing changes
- **THEN** the vehicle marker keeps projecting to the chosen anchor position
- **AND** the map content rotates about the display with the bearing

#### Scenario: Anchor restored after manual pan

- **WHEN** the user pans the map during navigation (follow suspended)
- **AND** the user then stops panning
- **THEN** follow mode re-engages and the vehicle marker returns to the routing anchor without a snap

#### Scenario: Host panel clearance clamps only the covered presets

- **GIVEN** the host draws its route-status/turn UI over the leading 40% of the surface width
- **WHEN** the driver selects a preset whose fraction falls inside that band (e.g. 10% width)
- **THEN** the resolved anchor SHALL be just inside the visible strip, clear of the host UI
- **AND** a preset outside the band (including the default center/center) SHALL keep its exact fraction
- **AND** with an RTL layout the mirrored (trailing) band SHALL clamp the corresponding opposite-side presets

#### Scenario: Bottom chrome clamps the vehicle above it

- **GIVEN** the host overlays the bottom of the map surface with control chrome (e.g. the AAOS bottom bar) beyond the surface it grants
- **WHEN** the routing anchor preset is in the bottom row and the anchor fraction would land under that chrome
- **THEN** the resolved anchor SHALL move up so the vehicle stays inside the host-guaranteed visible area
- **AND** presets not under the chrome SHALL keep their exact fraction

#### Scenario: Surface uses its own routing anchor

- **GIVEN** the phone's routing anchor differs from Android Auto's routing anchor
- **WHEN** navigation runs on Android Auto
- **THEN** the Android Auto routing anchor SHALL frame the map
- **AND** the phone's value SHALL NOT be applied

### Requirement: Routing anchor applies when the setting changes during navigation

The navigation follow-mode map SHALL re-frame at the routing anchor when the setting changes during active navigation: the change SHALL apply without restarting the navigation screen and without waiting for the next maneuver change.

#### Scenario: Anchor change applies during navigation

- **WHEN** the driver changes the routing anchor in the settings dialog during an active navigation session
- **AND** returns to the navigation map
- **THEN** follow mode re-frames the map at the new routing anchor

#### Scenario: Anchor applies on resume without a maneuver change

- **GIVEN** navigation is active and no maneuver change is pending
- **WHEN** the driver returns from the settings dialog with a new routing anchor
- **THEN** the map re-frames at the new anchor without requiring the next instruction change to trigger it

### Requirement: Manual map panning during navigation

The system SHALL provide a pan affordance on the navigation view while navigating, letting the driver move the map and pinch-zoom during routing, with follow mode, speed-driven auto-zoom and heading-up rotation suspended while panned and re-engaged on pan exit (see `auto/map-pan`).

#### Scenario: Pan button on navigation map strip

- **WHEN** the user is navigating
- **THEN** the navigation map action strip shows a pan button beside the route-description action

#### Scenario: Map panned during navigation

- **WHEN** the driver pans while navigating
- **THEN** the map viewport moves with the gesture and stays at the panned position

#### Scenario: Follow resumes after pan

- **WHEN** the driver exits pan mode during navigation
- **THEN** the map resumes following the vehicle

### Requirement: Navigation ends when the car session ends after arrival

When the car session ends and the navigation it presented had reached its destination, the system SHALL end that navigation; when the session ends with the destination not reached, navigation SHALL keep running. Reaching the destination while the session is live SHALL NOT end navigation on its own.

#### Scenario: Session ends after arrival — navigation ends

- **WHEN** the car session ends while navigation is active and the destination had been reached
- **THEN** navigation SHALL end: route guidance stops, the host navigation session ends and the ongoing notification is removed
- **AND** the transition SHALL follow the established stop path, so the car behaviours specified for a user-initiated stop (navigation view leaves, a leaveable root remains) hold unchanged

#### Scenario: Session ends without arrival — navigation continues

- **WHEN** the car session ends while navigation is active and the destination had not been reached
- **THEN** navigation SHALL keep running
- **AND** the phone SHALL keep its guidance and its ongoing notification

#### Scenario: Arrival alone does not end navigation

- **WHEN** the destination is reached while the car session is still live
- **THEN** navigation SHALL keep running with its guidance and travel estimate (arrival alone is not a stop)

#### Scenario: Session ends while no navigation is active

- **WHEN** the car session ends and no navigation is active
- **THEN** nothing SHALL change: no error, no navigation state transition

#### Scenario: Exit is confined when the host is already gone

- **WHEN** the car session ends after the host connection is gone and the destination had been reached
- **THEN** navigation SHALL still end, and no exception SHALL escape the session lifecycle callback

#### Scenario: End decision is diagnosable without coordinates

- **WHEN** the session ends and the end decision is taken
- **THEN** a diagnostics line SHALL record the decision (arrival fact, whether navigation was ended, and the remaining distance in metres when it is known)
- **AND** it SHALL carry no coordinates

### Requirement: Reroute keeps the navigation view on screen

While a reroute is being calculated the system SHALL keep the navigation view as the displayed screen for the whole calculation, however long it runs: the map stays drawn and usable, its instruction panel and trip metadata keep describing the route the vehicle is still on, and the wait is drawn on the map surface. No screen SHALL be pushed over the navigation view for a route calculation, and no cancel affordance SHALL be offered while navigation is active.

#### Scenario: Reroute notice over live navigation

- **WHEN** a reroute is running while navigation is active
- **THEN** the navigation view SHALL stay the displayed screen
- **AND** the map SHALL stay drawn and usable
- **AND** the wait SHALL be drawn on the live navigation view's map surface
- **AND** no screen SHALL be pushed over it
- **AND** no cancel affordance SHALL be offered
- **Case**: `auto: SessionScreenStackTest.aReroutePushesNoScreenHoweverLongItRuns`

#### Scenario: Rerouted route arrives

- **WHEN** the rerouted route arrives
- **THEN** the surface's wait SHALL end
- **AND** the navigation view SHALL continue with the new route
- **Case**: `auto: CalculationStripTest.theWaitEndsWithTheCalculation`

#### Scenario: A failed reroute keeps the map on screen

- **WHEN** the reroute's calculation fails
- **THEN** the navigation view SHALL stay the displayed screen
- **AND** the failure SHALL be reported on the map surface (see `route-calculation-feedback`)
- **Case**: `auto: SessionScreenStackTest.aFailedReroutePushesNoScreen`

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

### Requirement: The car's navigation view offers a way to change the destination and to end the session

The navigation template SHALL carry an action that opens the car's search to pick a new destination and an action
that ends the session, both beside the zoom actions, because a driver whose route is wrong otherwise has to stop and
reach the phone.

#### Scenario: A live session can be re-planned and ended from the car

- **WHEN** a car session is navigating and the driver chooses *change destination* or *end navigation* from the
  navigation view's action strip
- **THEN** the action strip carries both actions in order after the two zoom actions, and a tap on each new action
  reaches the callback the screen binds (the end-to-end host effects — the search opening over the map, the host
  receiving the root screen again — are owned by the device line `tasks.md` 3.2)
- **Case**: `NavigationScreenActionsTest#navigationActionStripCarriesTheFourActionsAndTheirTapsReachTheirCallbacks`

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
