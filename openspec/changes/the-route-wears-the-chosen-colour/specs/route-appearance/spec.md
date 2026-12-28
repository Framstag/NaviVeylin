## MODIFIED Requirements

### Requirement: Route keeps its established colors in dark presentation

In dark presentation the active route SHALL be drawn with the shipped dark fill over its opaque white casing: the fill is opaque `#7b1fa2` and the casing is white. The dark presentation's fill MUST clear the text contrast, casing contrast and hue distance predicates the palette holds; the daylight color rules SHALL NOT change it.

#### Scenario: Route in dark presentation

- **WHEN** the map renders the dark style variant with an active route and no chosen colour
- **THEN** the route fill is the dark palette fill `#7b1fa2`
- **AND** the route casing is white

#### Scenario: Daylight and dark route differ

- **WHEN** the same active route is shown once in daylight and once in dark presentation
- **THEN** the route fill and casing colors differ between the two variants
- **AND** each variant satisfies its own contrast rules

### Requirement: Both surfaces draw the route with the same colors

The phone map and the Android Auto map SHALL draw the active route with identical fill and casing colors for the same presentation and the same stored route colour, since both render through the same stylesheet and select the day/night variant through the same stylesheet flag.

- The presentation variant SHALL be selected by the resolved day/night state that the surface already pushes to the renderer
- No surface SHALL override the route colors independently (no per-surface route palette)

#### Scenario: Phone and car route colors match

- **WHEN** the phone map and the Android Auto map are both in daylight presentation with the same route active and the same stored route colour
- **THEN** both draw the route with the same fill and casing colors

#### Scenario: Car night route matches the phone night route

- **WHEN** the Android Auto host reports night state and the phone is in dark presentation
- **THEN** both draw the route with the same dark fill and white casing

## ADDED Requirements

### Requirement: The active route's fill colour is a day and a night choice

The active route's fill colour SHALL be a user choice per presentation (daylight and dark), stored as a hex colour or unset for the stylesheet default. A chosen colour SHALL be the route way's colour feature value, changing the fill in one frame without a stylesheet reload; the casing SHALL stay the stylesheet's constant.

#### Scenario: Chosen daylight colour

- **WHEN** the user picks an admissible colour for the daylight route
- **THEN** the daylight route fill is drawn in that colour
- **AND** the daylight casing stays the stylesheet's constant

#### Scenario: Chosen dark colour

- **WHEN** the user picks an admissible colour for the dark route
- **THEN** the dark route fill is drawn in that colour
- **AND** the dark casing stays white

#### Scenario: Unset colour keeps the stylesheet fill

- **WHEN** no route colour is stored for a presentation
- **THEN** the route is drawn with the stylesheet's own `@routeColor`
- **AND** the render request carries the sentinel `0`

### Requirement: An unreadable route colour is refused with its measurement

A route colour SHALL be admitted only if, composited over its presentation's casing, it reaches at least 4.5:1 against the way label, at least 1.25:1 against the casing, and at least 25 degrees of hue distance from every road class of that presentation. A refused colour SHALL leave the stored colour unchanged and SHOW the measured value against the required threshold in the picker.

#### Scenario: Daylight hue clash refused

- **WHEN** the user picks a daylight colour whose hue is within 25 degrees of a road class
- **THEN** the picker refuses it and shows the measured hue distance and the required 25 degrees
- **AND** the stored daylight colour is unchanged

#### Scenario: Night text contrast refused

- **WHEN** the user picks a dark colour whose composited centre is under 4.5:1 against the night way label `#cccccc`
- **THEN** the picker refuses it and shows the measured contrast and the required 4.5:1
- **AND** the stored dark colour is unchanged

### Requirement: Night route fill keeps night street labels legible

In dark presentation the composited colour of the active route fill SHALL reach at least 4.5:1 against the night way label `#cccccc`, because way labels are drawn after way fills and carry no halo.

#### Scenario: Night label on the shipped dark route

- **WHEN** the map renders the dark style variant with an active route and no chosen colour
- **THEN** the night way label colour reaches at least 4.5:1 against the route's composited fill
- **AND** the route's composited centre reaches at least 1.25:1 against its casing
