# Spec Delta

## MODIFIED Requirements

### Requirement: Content box acts as the app menu

The system SHALL use the map template's required content slot as the app menu, headed by the app icon and name, with entries for free driving, all favorites, POI search, search history, diagnostics, and about.

#### Scenario: Menu header shows app identity

- **WHEN** the map display is visible
- **THEN** the content menu header shows the app icon and the app name

#### Scenario: Menu entries open their screens

- **WHEN** the user taps "Free driving"
- **THEN** active navigation stops and the map re-centers on the current GPS position
- **WHEN** the user taps "All favorites"
- **THEN** the full favorites screen opens
- **WHEN** the user taps "Search for POIs"
- **THEN** the POI search screen opens
- **WHEN** the user taps "Search history"
- **THEN** the search history screen opens
- **WHEN** the user taps "Diagnostics"
- **THEN** the diagnostics screen opens
- **WHEN** the user taps "About"
- **THEN** the about screen opens

#### Scenario: History entry re-runs the search

- **WHEN** the user taps a search history entry
- **THEN** the search screen opens prefilled with that query and runs the search