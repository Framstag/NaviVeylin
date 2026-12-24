# Spec Delta — precise-location-results

## MODIFIED Requirements

### Requirement: Disambiguation fields on duplicate results

When a search result belongs to a duplicate group, the result item SHALL display additional fields to distinguish it from other group members.

#### Scenario: Name shown for duplicate
- **WHEN** a result is in a duplicate group
- **AND** the result has `name = "Aldi"`
- **THEN** the result item SHALL display "Aldi" as a distinguishing detail
- **Case**: `core: ResultRowTextTest.Duplicate results keep the object's own name`

#### Scenario: Object type shown for duplicate
- **WHEN** a result is in a duplicate group
- **AND** the result has `objectTypeName = "amenity_restaurant"` and `objectTypeDescription = "Restaurant"`
- **THEN** the result item SHALL display "Restaurant" as a distinguishing detail
- **AND** it SHALL NOT display the technical type name `amenity_restaurant`
- **Case**: `core: ResultRowTextTest.aDuplicateRowNamesTheTypeByItsDescription`

#### Scenario: Postal area shown for duplicate
- **WHEN** a result is in a duplicate group
- **AND** the result has `postalArea = "44139"`
- **THEN** the result item SHALL display "44139" as a distinguishing detail
- **Case**: `core: ResultRowTextTest.Duplicate results show disambiguation fields`

#### Scenario: Region tail shown for duplicate
- **WHEN** a result is in a duplicate group
- **AND** the result has `region = ["Dortmund", "NRW", "DE"]`
- **THEN** the result item SHALL display the most specific region component ("Dortmund") as a distinguishing detail
- **Case**: `core: ResultRowTextTest.Result shows label and region`

#### Scenario: Multiple fields combined
- **WHEN** a result is in a duplicate group
- **AND** the result has `name = "Aldi"`, `objectTypeDescription = "Restaurant"`, `postalArea = "44139"`, and `region = ["Dortmund", "NRW", "DE"]`
- **THEN** the result item SHALL display all available distinguishing fields, formatted as: "Aldi · Restaurant · 44139 · Dortmund"
- **Case**: `core: ResultRowTextTest.aDuplicateRowKeepsTheObjectsOwnNameAndItsTypesDescription`

### Requirement: Disambiguation fields use existing data only
All disambiguation fields SHALL be sourced from the existing `LocationEntry` fields — no new JNI or native code.

#### Scenario: No new native calls
- **WHEN** a search result is displayed with disambiguation fields
- **THEN** all displayed data SHALL come from `LocationEntry.name`, `LocationEntry.label`, `LocationEntry.objectTypeName`, `LocationEntry.objectTypeDescription`, `LocationEntry.postalArea`, and `LocationEntry.region`
- **AND** no new `OSMScoutClient` methods SHALL be added
- **Case**: none — a test cannot assert the absence of a native method; the property is the JNI parity gate's
  (`:app:checkNativeParity`, which reads every `public native` against the merged bridge)
