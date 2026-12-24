# Spec Delta — location-search

## MODIFIED Requirements

### Requirement: Result item display

Each search result item SHALL display the location label and its region/admin hierarchy. When multiple results share the same label, each item SHALL additionally show distinguishing fields (`objectTypeDescription`, `postalArea`, region tail) to help users differentiate, and SHALL fall back to `objectTypeName` only when the entry carries no description in the device language and none in English. A result that is a perfect match for the query SHALL carry the perfect-match marking (spec: search-result-ranking), which SHALL be combinable with the favorite marking.

#### Scenario: Result shows label and region
- **WHEN** search results are displayed
- **THEN** each result SHALL show the location name (`label`) and the region hierarchy (`adminRegionHierarchy` or `region` array joined)
- **Case**: `core: ResultRowTextTest.Result shows label and region`

#### Scenario: Duplicate results show disambiguation fields
- **WHEN** search results are displayed
- **AND** two or more results share the same `label`
- **THEN** each result in the duplicate group SHALL additionally show the object type's description (`objectTypeDescription`), `postalArea`, and the most specific `region` component
- **AND** these fields SHALL be formatted as a single detail line (e.g., "restaurant · 44139 · Dortmund")
- **Case**: `core: ResultRowTextTest.aDuplicateRowNamesTheTypeByItsDescription`

#### Scenario: A type without a description keeps its technical name
- **WHEN** a result in a duplicate group carries an `objectTypeName` and no `objectTypeDescription`
- **THEN** the detail line SHALL show the technical name in that position, not an empty part
- **Case**: `core: ResultRowTextTest.aDuplicateRowFallsBackToTheTypeName`

#### Scenario: Perfect match is marked

- **WHEN** a displayed result is a perfect match for the query
- **THEN** its row SHALL carry the perfect-match marking
- **AND** a row that is also a favorite SHALL show the favorite marking as well, not instead
- **Case**: `app: SearchResultMarkingComposeTest.perfectMatchIsMarkedAndExposesTheFactToAccessibility`

#### Scenario: Result item is tappable
- **WHEN** user taps a result item
- **THEN** the search panel SHALL dismiss
- **AND** the map SHALL center on the selected location's coordinates
- **AND** a marker SHALL be rendered at the selected location
- **Case**: `app: MapCanvasViewModelFollowModeTest.searchResultSelectionDisablesFollowModeAndCenters`
