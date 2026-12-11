# Proposal — the basemap manager's file is under the source-size bound

## Why

The `source-size` row watches lines per tracked file and files one item per path past its bound. On the base commit
`69e7c82548506363a0c1fc726ba0fee2099d3e6b` it measures one violation for this path, read from the row's own script:

```
$ bash tools/sensors/metrics/source-size.sh
source-size: lines=1057 path=osmscout-client-java/src/main/java/com/framstag/libosmscout/client/BasemapManager.java
{"path":"osmscout-client-java/src/main/java/com/framstag/libosmscout/client/BasemapManager.java",
 "measurement":"1057","verdict":"violation","baseline":"",
 "title":"osmscout-client-java/src/main/java/com/framstag/libosmscout/client/BasemapManager.java: 1057 lines"}
```

The bound is the row's (`tools/sensors/sensors.json`, id `source-size`, `threshold: 1000`, `comparison: greater-than`),
so 1057 lines is 57 over it.

**Root cause, one sentence:** the manager carries the whole Apache-style directory-listing grammar inline — the table
form, the pre-formatted form, and the date and size columns all three read — beside the network fetch, the archive
value type and the download worker it is named after, so the file crossed the row's bound instead of the grammar
having a type of its own (`BasemapManager.java:237-511` on the base commit).

**The red test, on the base commit.** One case,
`BasemapManagerSourceSizeTest.basemapManagerFileIsWithinTheSourceSizeRowsBound`, which reads the row's `threshold` from
the registry and the manager's own line count, and asserts the count is not over it. It fails on the base for the
number the item states:

```
tests=1 failures=1  evidence/red-on-base.xml  (2026-12-11T08:41:42.976Z,
                    ./gradlew :osmscout-client-java:test --tests '*BasemapManagerSourceSizeTest*')
failure: BasemapManager.java has 1057 lines, over the source-size row's bound of 1000
```

Owning requirement: `basemap-discovery`, "The manager's file is within the source-size bound" — added by this change.
Owning guideline section: `guidelines/BacklogTooling.md` §9 "Checks", the section that declares the `source-size` row,
its bound and its scope; its recipes file (`guidelines/BacklogTooling.recipes.md` §9) states the unit — lines per
tracked file, Kotlin and Java, the change tree out — and that the bound is the row's, one edit in `sensors.json`.

LOOP-ROUTE: guidelines/BacklogTooling.md §9

## What changes

- `BasemapListingParser.java` — a package-private final type beside the manager — holds the listing grammar the manager
  carried inline: `parseDirectoryListing` with the table readers (`parseTableListing`, `parseTableRow`, `tableCells`,
  `parseTableDate`, `parseApacheDate`), the pre-formatted readers (`parsePreformattedListing`, `parsePreformattedLine`,
  `parsePreformattedDate`), the size column (`parseSizeBytes`, `skipAsciiWhitespace`, `sizeUnitScale`, `scaledSize`,
  `isAsciiDigit`, `isAsciiWhitespace`) and the `APACHE_DATE_FORMAT` pattern those readers parse with.
- `BasemapManager` keeps the surface callers name: `parseVersionDate` (public), `fetchAvailableBasemaps` — which now
  calls `BasemapListingParser.parseDirectoryListing`, `getLatestBasemap`, the installed-basemap read, the download
  worker, and the two public value types `BasemapArchive` and `BasemapInfo`.
- `BasemapManagerTest` calls `BasemapListingParser.parseDirectoryListing` at its parse sites; every other name it uses
  is unchanged.
- One case, `BasemapManagerSourceSizeTest.basemapManagerFileIsWithinTheSourceSizeRowsBound`.

## Surface

```
$ tools/look.sh 'parseDirectoryListing'
LOOK: 19 matches in 7 files of /home/tim/projects/NaviVeylin/.pi/worktrees/loop for 'parseDirectoryListing'
LOOK-FILE: osmscout-client-java/src/test/java/com/framstag/libosmscout/client/BasemapManagerTest.java 12
LOOK-FILE: osmscout-client-java/src/main/java/com/framstag/libosmscout/client/BasemapManager.java 2
LOOK-FILE: openspec/changes/archive/… 5 files, an archived proposal and four frozen jacoco reports
```

1 case added, 12 test call sites rewritten, 1 production call site rewritten, 1 declaration moved. No fixture changes:
the listings the module parses are string literals in the test plus one class-loader resource
(`/basemap-listing-live.html`), and neither names a type.
