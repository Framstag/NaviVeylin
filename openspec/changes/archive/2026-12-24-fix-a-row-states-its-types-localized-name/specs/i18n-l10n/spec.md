# Spec Delta — i18n-l10n

## MODIFIED Requirements

### Requirement: An object type is shown by its description, in the device language

A surface that shows a location's, a point of interest's or a candidate's object type SHALL show the type's
description as the client resolved it, and SHALL fall back to the technical type name only when the database
carries no description in the device language and none in English. The description SHALL be asked for in the
device language when the native client is built.

#### Scenario: The client asks for the device language
- **WHEN** the native client is built on a device whose locale is German
- **THEN** the client's description language SHALL be German, not the builder's English default
- **Case**: `app: MapDownloadModuleClientConfigTest.carriesTheDescriptionLanguageToTheBuilder`

#### Scenario: A description replaces the technical name
- **WHEN** an entry carries `objectTypeDescription = "Restaurant"` and `objectTypeName = "amenity_restaurant"`
- **THEN** the type text SHALL be "Restaurant"
- **AND** it SHALL NOT be the identifier
- **Case**: `core: TypeLabelTest.theDescriptionWinsOverTheTypeName`

#### Scenario: An entry without a description keeps the technical name
- **WHEN** an entry carries an `objectTypeName` and an empty or blank description
- **THEN** the type text SHALL be the technical name
- **Case**: `core: TypeLabelTest.anEmptyDescriptionFallsBackToTheTypeName`

#### Scenario: A point-of-interest row states its type by the description
- **WHEN** a POI result carries `objectTypeDescription = "Hotel"` and `objectType = "tourism_hotel"`
- **THEN** the type part of its row SHALL be "Hotel"
- **Case**: `core: PoiRowTextTest.aPoiTypeRowNamesTheTypeByItsDescription`

#### Scenario: A candidate's type is its description
- **WHEN** a candidate carries `objectTypeDescription = "Hotel"` and `objectTypeName = "tourism_hotel"`
- **THEN** the candidate row's type SHALL be "Hotel"
- **Case**: `auto: CandidatePickerScreenTest.candidateTypeFromObjectTypeDescription`
