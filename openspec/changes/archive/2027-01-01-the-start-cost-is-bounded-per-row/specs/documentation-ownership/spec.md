## ADDED Requirements

### Requirement: A routing row is bounded by the sections it names

A row of the routing table SHALL cost at most 20 000 bytes, counted as the sum of the sections the row names, and
a row past that bound SHALL be a declared check's own condition, identified by the row's own first cell. The bound
SHALL be the bound of the check that measures it, so retuning it is one edit in the checks' registry. A route the
named document does not carry SHALL be named in the finding and left out of the sum, so a row's figure is a floor
rather than an estimate.

#### Scenario: A routing row past the bound is its own condition

- **WHEN** the sections one routing row names sum past the row bound while each of those sections is inside the
  section bound
- **THEN** the declared check reports the row as its own condition, carrying the summed byte count and the row as
  its identity, and names every route it left out of the sum
- **Case**: `sensors#routedRowSizeRow`

#### Scenario: A recorded row condition clears under its own identity

- **WHEN** a recorded row condition's row costs inside the bound, or the routing table names no such row any more
- **THEN** the check reports that condition clear under that row's identity, and a table with no row past the bound
  reports its own table-level clear
- **Case**: `sensors#routedRowSizeClearsWhenTheRowShrinks`
