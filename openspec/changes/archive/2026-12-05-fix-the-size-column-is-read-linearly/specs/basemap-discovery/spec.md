## ADDED Requirements

### Requirement: The listing's size column is read in linear time

The system SHALL read a basemap archive listing's size column with a forward scan whose work is bounded by the length
of the column, and SHALL NOT read it with an expression that backtracks over a column naming no unit: a size column of
`n` digits SHALL cost one pass over `n` characters, not one backtracking step per digit at every start position inside
the run.

#### Scenario: A table listing's size cell names no unit

- **WHEN** a table listing row's size cell holds 80 000 digits and names no `K`, `M` or `G`
- **THEN** the listing parses in under 2 seconds and that archive's size is reported as `0` bytes
- **Case**: `BasemapManagerTest.testTableListingSizeCellWithoutUnitIsReadLinearly`

#### Scenario: The size a listing states is still read as before

- **WHEN** a table listing states `769K`, ` 39M` or `2.4M` in its size cell
- **THEN** the sizes reported are `787456`, `40894464` and `2516582` bytes respectively
- **Case**: `BasemapManagerTest.testParseDirectoryListingSizes`
