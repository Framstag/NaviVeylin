# Spec Delta — settings-surface

## REMOVED Requirements

### Requirement: A link row leaves the surface

**Reason**: A row that opens another screen was the surface's way of pointing at the Map Manager and at
the About dialog. Both are surfaces of their own with no stored setting between them, so the two topics
that carried those pointer rows opened onto nothing the user could set. The entries are removed rather
than kept as links: the map menu already carries "Download Maps" and "About", and a settings page that
edits nothing is a page the user has to leave again. `SettingControl.LINK`,
`SettingControlPayload.Open`, `SettingsLinkTarget` and the surface's link branch go with this
requirement, so the settings surface no longer has a control kind whose only purpose is navigation.

**Migration**: Nothing to migrate on a device — no stored value and no settings-file field carried a
link. A user who reached the Map Manager through Settings → Karten & Daten now reaches it through the map
menu's "Download Maps" entry, which is unchanged; the About dialog keeps the map menu's "About" entry.

## MODIFIED Requirements

### Requirement: Every persisted phone setting is editable from the surface

The settings surface SHALL expose every persisted setting the phone can change, each exactly once, in the topic that owns its subject, and SHALL render those rows in every map state.

#### Scenario: Karte carries the map's presentation and handling

- **WHEN** the user opens the Karte topic
- **THEN** the page offers map style, POI symbols, dark mode with its ambient-light sensitivity, auto-zoom, orientation, keep screen on and the long-press delay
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

### Requirement: Every topic the root offers opens onto a row

A topic the settings root offers SHALL hold at least one row on its page. A surface SHALL NOT present a topic entry whose page renders nothing.

#### Scenario: No topic opens an empty page

- **WHEN** the settings root is enumerated
- **THEN** every topic it lists holds at least one row
- **AND** a topic that would hold none is removed from the root rather than shown empty
- **Case**: `SettingsRegistryTest#everyTopicTheRootOffersHoldsARow`
