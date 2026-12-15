## ADDED Requirements

### Requirement: The Type row shows the type's description

The `General/Type` row SHALL show the object type's description in the client's description language, and SHALL
show the entry's own value — the type's technical name — when the object carries no description for its type. The
substitution SHALL be made where both details surfaces resolve their rows, so the phone dialog and the car screen
show one value for that row.

#### Scenario: The Type row shows the type's description rather than its identifier

- **WHEN** the description service publishes the type's technical name as the `Type` entry's value —
  `amenity_restaurant` for a restaurant, `tourism_hotel` for a hotel — and the object carries the type's
  description (`restaurant`, `Hotel`)
- **THEN** the `Type` row SHALL show the label in the surface's own words and the description as its value, and SHALL
  NOT show the identifier
- **Case**: `LocationDetailsDialogComposeTest.typeRowShowsTheTypeDescriptionNotItsIdentifier`
- **Case**: `DetailsResolverTest.typeRowShowsTheTypeDescription`
- **Case**: `DetailsScreenTest.theTypeRowShowsTheTypeDescriptionRatherThanTheIdentifier`

#### Scenario: A type without a description keeps the row's own value

- **WHEN** the object carries no type description — null from a native library of an older vintage, or empty from a
  type configuration without one — and its `Type` entry's value is `tourism_hotel`
- **THEN** the `Type` row SHALL show `tourism_hotel`, because the row never vanishes and the surface has no other word
  for the type
- **Case**: `DetailsResolverTest.typeRowKeepsTheIdentifierWhenTheTypeCarriesNoDescription`
