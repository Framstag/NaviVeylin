## ADDED Requirements

### Requirement: The boundary hands a mergeable standing request to the landing

The item boundary SHALL hand each standing pull request of the owner's own that the forge does not answer
`CONFLICTING` to the close arm's landing, reading the forge's own `mergeable` field rather than a `CLEAN` merge state. A
request the forge answers `CONFLICTING` SHALL be left to the rebase pass, and a request whose mergeability the forge
has not computed yet (`UNKNOWN`) SHALL be handed so the arm's own mergeability wait reads it again.

#### Scenario: A request the forge has not judged is handed to the landing

- **WHEN** the boundary lists one owner request the forge reads `UNKNOWN` and one it reads `CLEAN`
- **THEN** both requests are handed to the landing, the `UNKNOWN` one included
- **Case**: `leftovers#aCleanRequestIsLanded`

#### Scenario: A request the forge calls conflicting is not handed to the landing

- **WHEN** the boundary lists an owner request the forge reads `CONFLICTING`
- **THEN** it is not handed to the landing
- **Case**: `leftovers#aCleanRequestIsLanded`
