# Tasks — the manager's file is under the source-size bound

- LOOP-ROUTE: guidelines/BacklogTooling.md §9
- LOOP-CHANGE: fix-the-basemap-manager-is-under-the-bound

## 1. The red case

- [x] 1.1 Add `osmscout-client-java/src/test/java/com/framstag/libosmscout/client/BasemapManagerSourceSizeTest.java`:
  one case, `basemapManagerFileIsWithinTheSourceSizeRowsBound`, reading the `source-size` row's `threshold` from
  `tools/sensors/sensors.json` and the manager's line count, asserting the count is not over the threshold.
  *Verify*: `./gradlew :osmscout-client-java:test --tests '*BasemapManagerSourceSizeTest*'` fails on the base with
  `BasemapManager.java has 1057 lines, over the source-size row's bound of 1000`; the XML is copied to
  `evidence/red-on-base.xml` in the run that produced it. — done: `evidence/red-on-base.xml`, tests=1 failures=1,
  2026-12-11T08:41:42.976Z.

## 2. The move

- [x] 2.1 Add `osmscout-client-java/src/main/java/com/framstag/libosmscout/client/BasemapListingParser.java`: package-private
  final class, private constructor, holding the base's grammar byte for byte — `parseDirectoryListing`, the table readers
  (`parseTableListing`, `parseTableRow`, `tableCells`, `parseTableDate`, `parseApacheDate`), the pre-formatted readers
  (`parsePreformattedListing`, `parsePreformattedLine`, `parsePreformattedDate`), the size column (`parseSizeBytes`,
  `skipAsciiWhitespace`, `sizeUnitScale`, `scaledSize`, `isAsciiDigit`, `isAsciiWhitespace`) and `APACHE_DATE_FORMAT`.
  *Verify*: every reader is still `static` and package-private, as the base had them, and the one import the new file
  takes is `BasemapManager.BasemapArchive` — the nested type callers keep naming from the manager. — done.
- [x] 2.2 Remove that grammar and the `APACHE_DATE_FORMAT` constant from `BasemapManager.java`, drop the two imports
  the constant took (`java.time.format.DateTimeFormatter`, `java.time.format.DateTimeParseException`), and point
  `fetchAvailableBasemaps` at `BasemapListingParser.parseDirectoryListing`.
  *Verify*: `bash tools/sensors/run.sh --only source-size` reports, for this path,
  `fingerprint=4262e642… verdict=clear measurement=775 issue=1304 action=commented (hysteresis)` — 775 lines,
  under the 1000 the row allows. — done.
- [x] 2.3 Rewrite the 12 `BasemapManager.parseDirectoryListing` call sites in `BasemapManagerTest.java` to
  `BasemapListingParser.parseDirectoryListing`; change no assertion.
  *Verify*: `./gradlew :osmscout-client-java:compileTestJava` succeeds and `git diff` on the file shows only the type
  name changed — 12 replacements, no other line. — done.

## 3. Green

- [x] 3.1 Run the module's suite and copy the XML in the run that produced it.
  *Verify*: `./gradlew :osmscout-client-java:test` — BUILD SUCCESSFUL, 0 failures; the case
  `basemapManagerFileIsWithinTheSourceSizeRowsBound` passes (`evidence/green/TEST-com.framstag.libosmscout.client.BasemapManagerSourceSizeTest.xml`,
  tests=1 failures=0, 2026-12-11T08:42:24.669Z), as do the module's listing cases under `BasemapListingParser`
  (`evidence/green/TEST-com.framstag.libosmscout.client.BasemapManagerTest.xml`). — done.

## 4. Completion, before the gate

- [x] 4.1 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-basemap-manager-is-under-the-bound --root .`
  reports no gap. *Verify*: `evidence-check: PASS` — C1 5 references, C2 2 tally pairs, C5 198 pointers in range,
  C6 2 of 2 routes resolved. — done.
- [x] 4.2 Classify this change's own delta in `tools/feature-list/specs.json` — one line per requirement id under the
  change's `specs/` that the file does not already name. *Verify*: the change's one capability delta is
  `basemap-discovery`, which `tools/feature-list/specs.json:42` already carries
  (`{"area": "offline-maps", "userVisible": false, "surfaces": ["phone", "car"]}`), so no row is owed. — done.
- [x] 4.3 `openspec archive --yes` with the delta it merges. *Verify*: `openspec/specs/basemap-discovery/spec.md`
  carries "The manager's file is within the source-size bound" and the change directory is
  `openspec/changes/archive/2026-12-11-fix-the-basemap-manager-is-under-the-bound/`. — done.

## 5. The gate

- [ ] 5.1 `./tools/loop/gate.sh` from the change root, once. *Verify*: its log's last line is `LOOP-GATE: tests=…
  failures=… errors=…`; the report quotes it verbatim. — the gate's own line is in the worker's report.
