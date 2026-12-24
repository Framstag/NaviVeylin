# Spec Delta — settings-taxonomy

## REMOVED Requirements

### Requirement: The settings root holds six topics and no deeper level

**Reason**: Two of the six entries were pointer topics, not settings: "Karten & Daten" held a row that
only opened the Map Manager screen and "Über NaviVeylin" one that only opened the About dialog. Neither
topic owned a stored value, so both opened onto a page with nothing to set. The map menu already carries
"Download Maps" and "About", so the two entries are removed and the root keeps the topics that own
settings.

**Migration**: No stored value, key or settings-file field is affected — the removed topics held no row
that read or wrote `AppSettings`. A user who reached the Map Manager through Settings → Karten & Daten
now reaches it through the map menu's "Download Maps" entry; the About dialog keeps the map menu's
"About" entry. Both remain the surfaces they were.

## ADDED Requirements

### Requirement: The settings root holds four topics and no deeper level

The settings root SHALL present exactly these four entries, in this order: Karte, Navigation & Route, Hinweise & Sprache, Erweitert. Selecting a topic SHALL open its rows, and no page below the root SHALL open another category page.

#### Scenario: Root lists the four topics

- **WHEN** the user opens the settings surface
- **THEN** the root shows exactly the four entries Karte, Navigation & Route, Hinweise & Sprache and Erweitert
- **AND** the root shows no individual setting row
- **Case**: `SettingsSurfaceTest#theRootShowsFourTopicsAndNoSettingRow`

#### Scenario: A topic page holds rows, not categories

- **WHEN** the user selects "Navigation & Route"
- **THEN** the page lists that topic's setting rows under section titles
- **AND** no row on that page opens a further category page
- **Case**: `SettingsSurfaceTest#aTopicPageShowsSections`

#### Scenario: The map data and about entries are not settings

- **WHEN** the settings root is enumerated
- **THEN** it holds no entry for the Map Manager and none for the About dialog
- **AND** the Map Manager stays a screen of its own and the About dialog a surface of its own, both reached from the map menu
- **Case**: `SettingsRegistryTest#theRootHoldsFourTopicsInOrder`

### Requirement: A topic that would hold no row is not offered

A settings topic SHALL hold at least one row before the root offers it. A subject that is a screen or a dialog rather than a stored value SHALL NOT be declared as a topic.

#### Scenario: A topic the root offers holds a row

- **WHEN** the settings root is enumerated
- **THEN** every topic it lists holds at least one row
- **AND** a topic that would hold none is removed from the root rather than shown empty
- **Case**: `SettingsRegistryTest#everyTopicTheRootOffersHoldsARow`
