# Design — the manager's file is under the source-size bound

## Root cause

`BasemapManager` carries two responsibilities that grew together: the manager itself (the base-URL and directory
reads, the fetch, the installed-basemap scan, the download worker and its cancellation handles) and the whole
Apache-style directory-listing grammar. The grammar is 275 lines of the file's 1057 on the base — `parseDirectoryListing`
and the table and pre-formatted readers it dispatches to, the size column they share, and the date pattern they parse
with (`BasemapManager.java:237-511`). Nothing about that grammar reads a manager field: every one of its methods is
`static`, so the file crossed the row's bound for no reason but where the code was written.

## The single fix

Move that grammar, as it stands, into `BasemapListingParser.java`: a package-private `final` class in the same package
with a private constructor, holding the static readers and the `APACHE_DATE_FORMAT` pattern they use, and nothing else.
`BasemapManager` keeps every name a caller resolves — the two public nested value types `BasemapArchive` and
`BasemapInfo`, the public `parseVersionDate`, `fetchAvailableBasemaps`, `getLatestBasemap`, the installed-basemap read
and the download worker — and its body calls `BasemapListingParser.parseDirectoryListing`. No signature a caller can
see changes except `parseDirectoryListing`'s owner, which was package-private and reached only from this module's own
test (`BasemapManagerTest`, 12 sites) and from `fetchAvailableBasemaps`.

This is a move, not a rewrite: the bytes of the grammar are the base's, and the case that guards it is the module's
existing listing cases, which still assert the same numbers through the same entry point under its new owner.

## Why the owning guideline section owes no edit

The route is `guidelines/BacklogTooling.md` §9 "Checks" (`LOOP-ROUTE: guidelines/BacklogTooling.md §9`), the section
that declares the `source-size` row, its bound and its scope. This change does not move any of the three: the row still
watches lines per tracked file over `*.kt` and `*.java` with the change tree out, the bound is still the `threshold` in
`sensors.json`, and the comparison is still `greater-than`. What changes is one measured path's count, which is the
condition clearing rather than the rule moving — so §9's text stays byte for byte and owes no hunk. Its recipes file
(`guidelines/BacklogTooling.recipes.md` §9) already states the unit and that the bound is the row's, one edit in
`sensors.json`; nothing there is contradicted.

## Blast radius

- One production file gains a new type: `osmscout-client-java/src/main/java/com/framstag/libosmscout/client/BasemapListingParser.java`.
- `BasemapManager.java` loses 275 lines of grammar, the `APACHE_DATE_FORMAT` constant and two now-unused imports
  (`java.time.format.DateTimeFormatter`, `java.time.format.DateTimeParseException`), and gains one call to the new type.
  1057 → 775 lines, 225 under the bound.
- `BasemapManagerTest.java`: 12 call sites change the class they name, no assertion changes.
- One new test class. No spec outside this change's delta, no fixture, no resource, no gradle file, no wire format, no
  native signature.

## Rollback

Revert the change's commit. The two production files are self-contained — no state, no schema, no configuration and no
caller outside this module names `parseDirectoryListing` — so a revert restores the base tree byte for byte.

## Alternatives eliminated

- **Restate the bound as a constant in the case.** Rejected: the registry already owns the bound, and a constant in the
  module would be a second owner that a retune of the row leaves stale. The case reads `threshold` from
  `tools/sensors/sensors.json` instead.
- **Move the two public value types (`BasemapArchive`, `BasemapInfo`) to top-level files.** Rejected: callers name them
  as `BasemapManager.BasemapArchive` and `BasemapManager.BasemapInfo` (`app/src/main/java/com/naviveylin/platform/mapmanager/BasemapViewModel.kt`),
  and the module is an Android port that keeps upstream's shape (`guidelines/Design.md` §5, `native-parity.txt`). A
  source-breaking type move for 80 lines where 275 non-API lines were available is the worse trade.
- **A delegating `parseDirectoryListing` left on the manager** so the test needs no edit. Rejected: production would
  then carry a method that exists only to forward, and the grammar would still be reached through two names. The 12
  test sites are mechanical and change no assertion.
- **Split the grammar further, into a table reader and a pre-formatted reader.** Rejected as not this item: both forms
  are one grammar (a directory listing) and one of them is the fallback for the other, so a second type would divide a
  unit this change does not need divided to clear a bound it clears 225 lines under.
