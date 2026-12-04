# Map Styles Specification

## Purpose

Lets users choose which map stylesheet the renderer uses, from every top-level
stylesheet bundled with the app, on both the phone and Android Auto surfaces.

## Requirements

### Requirement: Style display name is file name without postfix
Each selectable style SHALL be shown with the stylesheet file name without the
`.oss` postfix (e.g. `cycle.oss` is shown as `cycle`).

#### Scenario: Display name derived from file name
- **WHEN** the picker shows the style for the file `winter-sports.oss`
- **THEN** the displayed name is `winter-sports`

### Requirement: Style selection is persisted
The selected map style SHALL be persisted across app restarts. The default
selection SHALL be `standard`.

#### Scenario: Selection survives restart
- **WHEN** the user selects `cycle` as the map style and restarts the app
- **THEN** `cycle` remains the selected map style

#### Scenario: Default on first start
- **WHEN** the user has never changed the map style
- **THEN** the selected map style is `standard`

### Requirement: Phone settings entry
The phone app SHALL provide a map style picker in its settings. Selecting a
style in the picker SHALL switch the map rendering to that style immediately.

#### Scenario: Switching style from phone settings
- **WHEN** the user selects `motorways` in the phone settings picker
- **THEN** the map re-renders using the `motorways` stylesheet

#### Scenario: Switch is applied immediately
- **WHEN** the user changes the style in the phone settings picker
- **THEN** the change takes effect on the visible map without an app restart

### Requirement: Android Auto settings entry
The Android Auto app SHALL provide a map style picker in its settings. The
selection SHALL be shared with the phone app through the common persisted
setting.

#### Scenario: Switching style from Android Auto settings
- **WHEN** the user selects `winter-sports` in the Android Auto settings picker
- **THEN** the car map re-renders using the `winter-sports` stylesheet

#### Scenario: Phone selection applies in the car
- **WHEN** the user selected `cycle` on the phone and later starts an Android Auto navigation session
- **THEN** the car map renders with the `cycle` stylesheet

### Requirement: Persisted style applied on start
On app start, the app SHALL apply the persisted map style to the renderer
before or as part of the first map display.

#### Scenario: Applied style at startup
- **WHEN** the app starts with `winter-sports` as the persisted selection
- **THEN** the first map display renders with the `winter-sports` stylesheet

### Requirement: Failed style switch keeps previous style
If a stylesheet cannot be loaded — the interactive style switch, the persisted style applied at app start, a style-flag change (e.g. `daylight`) or the on-device stylesheet refresh — the style that was active before the attempt SHALL remain the style in effect for the user, and the app SHALL report the failure: a non-blocking message and a `DiagnosticsLog` entry, naming the style that is active after the attempt. The report SHALL be the same wording on the phone and on the car surfaces.

#### Scenario: Unparsable stylesheet keeps current style
- **WHEN** the renderer fails to parse the newly requested stylesheet
- **THEN** the map keeps rendering with the previously active style

#### Scenario: Failure is visible
- **WHEN** a style switch fails to load
- **THEN** the app reports the failure through its error reporting channel

#### Scenario: Persisted style fails at startup
- **WHEN** the app starts with a persisted style whose stylesheet fails to parse
- **THEN** the map renders with the default `standard` style and the failure is reported

#### Scenario: Style flag change fails
- **WHEN** a style flag change (daylight/night) makes the active stylesheet fail to load
- **THEN** the previously active style stays in effect and the failure is reported

#### Scenario: Failure is reported once per attempt
- **WHEN** a stylesheet load fails on any of the paths above
- **THEN** exactly one failure report reaches the app's error reporting channel and the diagnostics log

### Requirement: Style load failure is visible on both surfaces
The failure SHALL be reported with the same wording on the phone and on the car surfaces, and the report SHALL be non-blocking: a message, never a dialog that interrupts navigation guidance. Platform-specific placement of the message is allowed.

#### Scenario: Phone reports the failure
- **WHEN** a stylesheet fails to load while the phone map is visible
- **THEN** the app shows a non-blocking message and writes a diagnostics log entry

#### Scenario: Car reports the failure
- **WHEN** a stylesheet fails to load during a car session
- **THEN** the car session surfaces the same wording and navigation guidance continues uninterrupted

#### Scenario: Failure without a visible map
- **WHEN** a stylesheet fails to load while no map surface is visible (app in the background)
- **THEN** the failure is recorded in the diagnostics log and the message is shown at the next opportunity the map is visible

### Requirement: Icon-versus-symbol preference is a persisted phone setting

The app SHALL expose a persisted user setting that selects which of a style entry's two renderings is
used when the active stylesheet defines both a raster icon name and a vector symbol for the same map
object. The default SHALL keep the raster icon in precedence, which is the behavior in effect before
this setting existed, and the value SHALL be persisted across app restarts.

#### Scenario: Default on first start

- **WHEN** the user has never changed the setting
- **THEN** the raster icon keeps precedence when its image is available

#### Scenario: Setting survives restart

- **WHEN** the user enables the preference and restarts the app
- **THEN** the preference is still enabled

#### Scenario: Independent of the selected style

- **WHEN** the user switches the map style while the preference is enabled
- **THEN** the preference stays enabled and applies to the newly selected style

### Requirement: Preference decides which rendering is drawn when both exist

While the preference is enabled the renderer SHALL draw the symbol of an entry that defines both a
raster icon and a symbol. While it is disabled the renderer SHALL draw the raster icon whenever its
image is available and the symbol otherwise. An entry defining only one of the two SHALL keep drawing
that one either way.

#### Scenario: Symbol drawn while the preference is enabled

- **WHEN** the preference is enabled and a style entry defines both a symbol and a raster icon whose image is available
- **THEN** the map draws the symbol for that object

#### Scenario: Icon-only entry keeps its raster icon

- **WHEN** the preference is enabled and a style entry defines a raster icon and no symbol
- **THEN** the map draws the raster icon for that object

#### Scenario: Symbol-only entry is unaffected

- **WHEN** a style entry defines a symbol and no raster icon name, with either value of the preference
- **THEN** the map draws the symbol for that object

#### Scenario: Disabled preference keeps the icon-first order

- **WHEN** the preference is disabled and a style entry defines both, with its image available
- **THEN** the map draws the raster icon for that object

#### Scenario: Disabled preference keeps the symbol fallback

- **WHEN** the preference is disabled and the raster icon's image cannot be loaded
- **THEN** the map draws the symbol for that object

### Requirement: Preference is applied at start and on change

On app start the persisted preference SHALL be applied to the renderer before or as part of the first
map display. Changing it while a map surface is visible SHALL take effect without an app restart, and
SHALL leave no frame or cached map tile rendered under the previous preference.

#### Scenario: Preference applied at startup

- **WHEN** the app starts with the preference enabled
- **THEN** the first map display already uses the symbol rendering

#### Scenario: Change takes effect without restart

- **WHEN** the user changes the preference while the map is visible
- **THEN** the visible map re-renders with the new rendering without an app restart

#### Scenario: No cached rendering from the previous preference survives

- **WHEN** the preference changes
- **THEN** cached map tiles and pending frames from the previous preference are discarded rather than displayed

### Requirement: Phone control for the preference

The phone app SHALL provide the preference as a control in its map options, together with the map
style picker, and SHALL show its current state.

#### Scenario: Control is reachable next to the style picker

- **WHEN** the user opens the phone map options
- **THEN** the preference control is shown with the map style picker

#### Scenario: Control shows the current state

- **WHEN** the preference is enabled
- **THEN** the control shows it as enabled

### Requirement: Car surface follows the shared preference without a control

The Android Auto / AAOS map surface SHALL render with the persisted preference, shared with the phone
as the map style selection is, and SHALL NOT offer a control of its own for it.

#### Scenario: Car renders the phone's choice

- **WHEN** the phone has the preference enabled and a car navigation session renders the map
- **THEN** the car map draws the symbol rendering

#### Scenario: Car offers no control

- **WHEN** the user opens the car variant's settings
- **THEN** no control for this preference is offered there

### Requirement: A style switch loads the stylesheet set once

A style switch SHALL cost one load of the stylesheet set. The native load installs the new style together with
the stylesheet flags that are currently enabled (`daylight` included), so the app SHALL NOT apply a flag after a
load it performed. The day/night flag SHALL be applied once per changed value, and SHALL NOT be held back until
a style load has succeeded: the native side stores it before any database is open and installs it when one opens.

#### Scenario: Car style switch loads the stylesheet set once

- **WHEN** the shared map style changes and a started car map screen applies it
- **THEN** the stylesheet set is loaded once for the new style
- **AND** no stylesheet flag is applied after that load
- **Case**: `auto: MapScreenTest` "a style switch loads the stylesheet set once"

#### Scenario: A flag requested before the databases are open is applied once they are

- **WHEN** a started car map screen resolves a day/night value before any style load has succeeded
- **THEN** the stylesheet flag is applied once, without waiting for a style load
- **Case**: `auto: MapScreenTest` "the flag is applied before any style load succeeds"

### Requirement: Only route-capable styles are selectable

The app SHALL offer as a selectable map style every bundled top-level stylesheet whose file carries the shared
route rule (`MODULE "include/route"`) and SHALL NOT offer a bundled stylesheet that does not, because a stylesheet
without that module draws no active route, no `_route_start`/`_route_end` pins, no GPX track and no favourite or
selected-search marker. `basemap-render.oss`, the basemap's internal stylesheet, SHALL NOT be offered either. The
offered set SHALL be the same on the phone and in Android Auto, and a style list read from the device at run time
SHALL be cut to it, so no surface can offer a style the other one does not.

#### Scenario: Every selectable style carries the route module

- **WHEN** the app offers its selectable map styles — `cycle`, `standard` and `winter-sports`
- **THEN** each of those stylesheets includes `MODULE "include/route"`, so the active route, its start and end pins,
  the GPX track and the favourite markers are drawn while it is selected
- **Case**: `BundledMapStylesRouteCaseTest#everySelectableStyleIncludesTheRouteModule`

#### Scenario: A bundled style without the route module is not offered

- **WHEN** a bundled top-level stylesheet carries no `MODULE "include/route"` — `boundaries`, `coastlines`,
  `motorways`, `public-transport` and `railways` today
- **THEN** its name is not in the offered set, so a style that cannot draw the route is never selectable
- **Case**: `BundledMapStylesRouteCaseTest#everyBundledStyleWithoutTheRouteModuleIsNotSelectable`

#### Scenario: The list read from the device is cut to the offered set

- **WHEN** the device reports every bundled stylesheet through `getAvailableStyleSheets()`
- **THEN** the picker's list is the offered set and `public-transport` is absent
- **Case**: `MapCanvasViewModelStyleTest#availableStyleSheetsOfferOnlyTheStylesThatDrawTheRoute`

#### Scenario: Basemap stylesheet not offered

- **WHEN** the user opens the map style picker
- **THEN** `basemap-render` is not listed as a selectable style
- **Case**: `MapCanvasViewModelStyleTest#availableStyleSheetsExposedInUiState`
