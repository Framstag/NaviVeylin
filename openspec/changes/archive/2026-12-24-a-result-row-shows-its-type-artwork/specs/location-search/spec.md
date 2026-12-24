# Spec Delta — location-search

## ADDED Requirements

### Requirement: Search result row type artwork keeps its own colours

A search result row that has type artwork SHALL draw that artwork in the colours the active
stylesheet gives it; the phone surface SHALL NOT recolour the artwork with the primary colour.

#### Scenario: A result row keeps its type artwork's own colours

- **WHEN** a phone search result row displays type artwork carrying multiple colours
- **THEN** the row SHALL draw the artwork's pixels in those colours rather than a single primary
  colour
- **Case**: `app: SearchResultRowArtworkRasterTest.the row's leading slot keeps the type artwork's own colours`

#### Scenario: Multi-colour artwork keeps its colours through the conversion

- **WHEN** the type-artwork source returns an ARGB pixel buffer with multiple colours
- **THEN** the cached row bitmap SHALL carry those pixel colours unchanged
- **Case**: `core: SearchRowIconsTest.Multi-colour artwork keeps its colours through the conversion`
