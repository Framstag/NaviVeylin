# Spec Delta — domain-vocabulary

## MODIFIED Requirements

### Requirement: Surfaces are declared per grammatical role

A row SHALL declare one surface per grammatical role it occupies — type, property, operation, event,
constant — together with the forms forbidden in that role. A `fun` declaration SHALL be read as an
`operation`, except that a `@Composable` function SHALL be read as a `component`. A physical quantity
attribute SHALL name its unit, and a boolean attribute SHALL carry a prefix.

#### Scenario: A forbidden form in its role

- **WHEN** a type's row declares `Basemap` and the code declares `BaseMap`
- **THEN** the check fails with `drift`, naming the row, the file and the line
- **Case**: `glossary#aForbiddenFormInItsRoleIsDrift`

#### Scenario: A declared kind with no surface

- **WHEN** a row declares kind `value` and the term's only observed surface is a type of another kind
- **THEN** the check fails with `kind-mismatch`, naming both kinds
- **Case**: `glossary#aDeclaredKindWithNoSurfaceIsARefusal`

#### Scenario: A boolean with no prefix

- **WHEN** a declared boolean surface is observed as `followMode: Boolean`
- **THEN** the check fails with `bool-prefix`, naming the surface and the accepted prefixes
- **Case**: `glossary#aBareBooleanIsRefused`

#### Scenario: A physical attribute with no unit

- **WHEN** a row declares an attribute carrying a physical quantity and names no unit
- **THEN** the check fails with `unit-missing`, naming the row
- **Case**: `glossary#aPhysicalAttributeWithoutUnitIsRefused`

#### Scenario: A composable is a component, not an operation

- **WHEN** a `@Composable` function is declared beside a lowerCamelCase function and a row declares the
  lowerCamelCase operation's surface
- **THEN** the composable's name is read as a component and the check reports no `drift`
- **Case**: `glossary#aComposableIsNotAnOperation`
