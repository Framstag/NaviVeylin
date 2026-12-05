## ADDED Requirements

### Requirement: The basemap queries and the delete close the directory streams they open

The basemap queries the settings screen runs — whether a basemap is installed, what its info is, and how large it is
— and the recursive delete of an installed basemap directory SHALL close every directory stream they open before they
return, including a listing whose terminal operation stops at its first match, and the cleanup of a partially
downloaded directory SHALL close the one it opens. A directory descriptor SHALL NOT be left to be released by a later
collection: the query that opened it is the owner of its lifetime.

#### Scenario: The installed-basemap queries leave no descriptor behind

- **WHEN** the three installed-basemap queries are asked a hundred times over an installed basemap
- **THEN** the process's open-descriptor count does not grow by more than a handful across those rounds, because each
  query closes the directory stream it opens before it returns rather than leaving it to a collection
- **Case**: `BasemapManagerInstalledTest.theInstalledBasemapQueriesCloseTheStreamsTheyOpen`
