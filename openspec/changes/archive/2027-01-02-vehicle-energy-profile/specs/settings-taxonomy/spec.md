# Spec Delta — settings-taxonomy

## REMOVED Requirements

### Requirement: The settings root holds four topics and no deeper level

**Reason**: The root gains a fifth topic, Fahrzeug (spec: `vehicle-profile`), so the four-topic statement is no longer true.

**Migration**: Replaced by "The settings root holds five topics and no deeper level"; the four original scenarios carry over with the root enumeration updated to five entries.

## ADDED Requirements

### Requirement: The settings root holds five topics and no deeper level

The settings root SHALL present exactly these five entries, in this order: Karte, Navigation & Route, Fahrzeug, Hinweise & Sprache, Erweitert. Selecting a topic SHALL open its rows, and no page below the root SHALL open another category page.

#### Scenario: Root lists the five topics

- **WHEN** the user opens the settings surface
- **THEN** the root shows exactly the five entries Karte, Navigation & Route, Fahrzeug, Hinweise & Sprache and Erweitert
- **AND** the root shows no individual setting row
- **Case**: `SettingsSurfaceTest#theRootShowsFiveTopicsAndNoSettingRow`

#### Scenario: A topic page holds rows, not categories

- **WHEN** the user selects "Navigation & Route"
- **THEN** the page lists that topic's setting rows under section titles
- **AND** no row on that page opens a further category page
- **Case**: `SettingsSurfaceTest#aTopicPageShowsSections`

#### Scenario: The map data and about entries are not settings

- **WHEN** the settings root is enumerated
- **THEN** it holds no entry for the Map Manager and none for the About dialog
- **AND** the Map Manager stays a screen of its own and the About dialog a surface of its own, both reached from the map menu
- **Case**: `SettingsRegistryTest#theRootHoldsFiveTopicsInOrder`
