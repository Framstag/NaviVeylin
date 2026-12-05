# The basemap queries and the delete close the directory streams they open

## Why

The item is the sensor's, and the sensor is the measurement: `tools/sensors/metrics/sonar-reliability.sh` reports
**6** `java:S2095` findings at or above the floor with a bound of **0**, and every one of them is a stream over a
directory that the code opens and never closes — five in `BasemapManager.java` (base `b1ed5f0`: `:471`, `:479`,
`:505`, `:525`, `:863`) and one in `MapDownloadManager.java` (`:278`). `Files.list` and `Files.walk` return a stream
that owns a directory descriptor, and each of those six consumes it with a terminal operation and no `close`: the
handle's lifetime is left to whatever the collector happens to do afterwards.

The one of the six whose terminal operation stops at its first match is the one that leaks today:
`isBasemapInstalled` (`BasemapManager.java:505` in the base, `:511` in this tree) stops the listing at the first
`.osmscout`, `.idx` or directory it sees, and a walk abandoned mid-traversal never closes the directory stream it
holds. The settings screen asks that question every time it is shown, so the descriptors accumulate over a session.

- **root cause** — one mechanism explains all six: the stream a directory listing returns is a resource, and this code
  treats it as a value, so the descriptor outlives the query that opened it.
- **red case** — `BasemapManagerInstalledTest.theInstalledBasemapQueriesCloseTheStreamsTheyOpen` is red on the tree
  without the fix: `100 rounds of the three queries leave 200 descriptor(s) open` — JUnit XML `tests=7 failures=1`,
  `2026-12-05T03:48:00.842Z` (`evidence/red-on-base.xml`), green with it `tests=7 failures=0`,
  `2026-12-05T03:49:32.442Z` (`evidence/green-on-change.xml`).
- **requirement** — `map-download-infrastructure`, "The basemap queries and the delete close the directory streams
  they open": the descriptor a listing opens is released when the query returns.
- **route** — `guidelines/Design.md`, section 12 "General engineering principles", the section `AGENTS.md` routes an
  engineering principle to; this change gives it the rule it was missing.

LOOP-ROUTE: guidelines/Design.md §12

## What changes

Six streams, one shape, in the two files the sensor names: each `Files.list` / `Files.walk` that the code consumed
without closing is now the resource of a `try` block, so the descriptor is released on the way out of the block rather
than on a later collection.

- `BasemapManager.getInstalledBasemapInfo` — both walks (`BasemapManager.java:472`, `:483`).
- `BasemapManager.isBasemapInstalled` — the listing that stops at its first match (`:511`).
- `BasemapManager.getInstalledBasemapSize` — its walk (`:533`).
- `BasemapManager.deleteDirectory` — the walk the recursive delete sorts and drains (`:873`).
- `MapDownloadManager.cleanupDirectory` — the walk the partial-download cleanup drains (`MapDownloadManager.java:277`).

The shape is the module's own, not a new one: `BasemapManager.java:896`, `:922` and `:927` and
`OSMScoutClient.java:171` already read a directory listing this way, so the delta makes the six sites agree with the
four that were right.

`guidelines/Design.md`, section 12 "General engineering principles", gains the rule those ten sites now keep: a handle the code opens is closed by the code
that opened it, before it returns.

`surface: 6 stream declarations, 1 guideline bullet — tools/look.sh 'Files.list\(|Files.walk\(' over
osmscout-client-java/src/main/java names the ten sites (six changed, four already closed).`

## Open decisions

None: one mechanism, one shape, six call sites, one rule.
