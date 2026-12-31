# Spec Delta

## MODIFIED Requirements

### Requirement: Every persisted phone setting is editable from the surface

The settings surface SHALL expose every persisted setting the phone can change, each exactly once, in the topic that owns its subject, and SHALL render those rows in every map state.

#### Scenario: Karte carries the map's presentation and handling

- **WHEN** the user opens the Karte topic
- **THEN** the page offers map style, POI symbols, dark mode with its ambient-light sensitivity, auto-zoom, orientation, keep screen on, the long-press delay and the map source row
- **Case**: `SettingsSurfaceRowsTest#theKartePageRendersEveryRowItDeclares`

#### Scenario: Erweitert carries the rendering trade-off

- **WHEN** the user opens the Erweitert topic
- **THEN** the page offers the rendering row, which chooses between the tile cache and the direct path and carries its short help line
- **AND** no other row sits on that page
- **Case**: `SettingsSurfaceRowsTest#theAdvancedPageRendersItsRow`

#### Scenario: Navigation & Route carries routing values

- **WHEN** the user opens the Navigation & Route topic
- **THEN** the page offers the three vehicle maximum speeds, the three avoidance switches and the vehicle anchors for routing and free driving
- **Case**: `SettingsSurfaceRowsTest#theNavigationTopicCarriesTheRoutingValues`

#### Scenario: Hinweise & Sprache carries the announcement values

- **WHEN** the user opens the Hinweise & Sprache topic
- **THEN** the page offers both voice guidance switches, GPS announcements, lane hints and the overspeed warning delta
- **Case**: `SettingsSurfaceVoiceSwitchesTest#bothSwitchesAreShownAndPersisted`

#### Scenario: The surface is not mode-dependent

- **WHEN** the map state is BROWSE and the settings surface is opened
- **THEN** the same rows are offered as in NAVIGATION
- **AND** no row is hidden because of the map state
- **Case**: none — `SettingsSurfaceHost` takes no map mode, so no case can vary it: the surface is built from the registry alone

## ADDED Requirements

### Requirement: The map source row opens the source editor

The Karte topic SHALL offer a phone-only "Map source" row under a "Map data source" section that names the
active source. Selecting the row SHALL open a source editor sheet carrying the source choice, the repository
base URL with its test action, the test outcome and the source-switch confirmation. A confirmed change SHALL
persist through the settings writer and reach the Map Manager.

#### Scenario: The Karte page offers the map source row

- **WHEN** the user opens the Karte topic
- **THEN** the page shows a "Map source" row under the "Map data source" section
- **AND** the row names the active source
- **Case**: `SettingsSurfaceRowsTest#theMapSourceRowNamesTheActiveSource`

#### Scenario: Selecting the map source row opens the editor

- **WHEN** the user selects the map source row
- **THEN** the source editor opens showing the provider choices, the repository URL field and the test action
- **Case**: `MapSourceEditorTest#theRowOpensTheSourceEditor`

#### Scenario: The map source row is phone-only

- **WHEN** the car's preferences are enumerated
- **THEN** no map source row is offered
- **Case**: `SettingsSurfaceRowsTest#theMapSourceRowIsPhoneOnly`

#### Scenario: A confirmed source change persists

- **WHEN** the user confirms a source change in the source editor
- **THEN** the stored selection is the newly chosen source
- **AND** the Map Manager shows that source as active
- **Case**: `MapSourceEditorTest#aConfirmedSwitchPersistsTheSource`
