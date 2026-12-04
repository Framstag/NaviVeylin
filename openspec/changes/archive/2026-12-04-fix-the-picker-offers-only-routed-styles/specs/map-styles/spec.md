## REMOVED Requirements

### Requirement: All bundled styles are selectable

**Reason**: it is contradicted as written. `stylesheets/include/route.oss` is the only definition site of the route
line, the `_route_start`/`_route_end` pins, the `_track` GPX track and the `_favorite`/`_search_selected` markers, and
only `standard.oss`, `cycle.oss` and `winter-sports.oss` include it — so offering every bundled stylesheet offers
five styles in which the user navigates with no route drawn at all. The successor requirement is "Only
route-capable styles are selectable" below.

## ADDED Requirements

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
