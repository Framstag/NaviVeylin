# Tasks — the mapsource package is split into its feature row and its port row

Item #1635. Parent capabilities: `package-structure` (*A row's extent is bounded, and the grant to exceed it
cannot outlive a split*, *An interface is a port*) and `architecture-test-suite` (*The baseline is shrink-only*,
*A green run reports what it verified*).

LOOP-ROUTE: guidelines/Structure.md §5

## 1. Declare the two rows and move the port declarations

- [x] 1.1 `architecture/structure.tsv` — keep the `core  com.naviveylin.core.mapsource  feature  mapsource
  concept,port` row, add `core  com.naviveylin.core.mapsource.port  port  -  concept` beside it, and record the
  split in the file's comment block. Verify: the declaration reads 58 rows and
  `architecture/structure.tsv:139` names the new port row.
  — Done. Rows 57 → 58; `architecture/structure.tsv:138` and `architecture/structure.tsv:139` carry the two
  rows.
- [x] 1.2 `core/src/main/java/com/naviveylin/core/mapsource/` — move `RepositoryFailure.kt`, `RepositoryFetcher.kt`,
  `MapSource.kt` and `RepositoryUrlPlanner.kt` into `port/`; extract the port interfaces and vocabulary from
  `BasemapManifest.kt`, `DatabaseMetadata.kt`, `DownloadPlan.kt`, `MapSourceMarker.kt`, `MapUpdateCheck.kt`,
  `RegionIndex.kt`, `RepositorySource.kt` and `StaleInstallCheck.kt` into their `port/` files; fold
  `FileVerifier` into `DatabaseDownloader.kt` (`DatabaseDownloader.kt:207`). Verify: the feature row holds 15
  production files and the port row 12, and every parser/service file keeps its remaining declaration.
  — Done. `core.mapsource` 15 files, `core.mapsource.port` 12 files.
- [x] 1.3 Rewrite every importer of the moved declarations under `app/src/main/java`,
  `app/src/test/java` and `core/src/test/java` to import from `com.naviveylin.core.mapsource.port`.
  Verify: the three modules' unit-test sources compile and the affected test suites pass.
  — Done. Focused architecture run green (`MapsourceSplitTest` `tests="1" failures="0"`,
  `StructureReportTest` `tests="3" failures="0"`) and the full unit-test run completed green before the gate.

## 2. Retire the baseline grants and update the green-run figures

- [x] 2.1 `architecture/baseline.tsv` — delete the eleven grants owned by `mapsource-package-split` (the
  `core com.naviveylin.core.mapsource` row-extent entry and the ten `interface is a port` entries) and record the
  drop in the comment block (`architecture/baseline.tsv:92`). Verify: no baseline entry names
  `com.naviveylin.core.mapsource`, and the green run's exemptions drop 19 → 8.
  — Done. The eleven entries are deleted; the comment records 15 and 12 production files.
- [x] 2.2 `architecture/src/test/kotlin/com/naviveylin/architecture/StructureReportTest.kt` — set the green
  figures to rows 58 and exemptions 8 and correct the comment `StructureReportTest.kt:27`. Verify: the focused
  architecture test passes with its green XML copied into `evidence/`.
  — Done. `evidence/green-StructureReportTest.xml` records `tests="3" failures="0"`; the summary line carries
  rows=58 exemptions=8.

## 3. Guard the split and verify the evidence

- [x] 3.1 `architecture/src/test/kotlin/com/naviveylin/architecture/MapsourceSplitTest.kt` — add
  `mapsourceSplitRetiresItsBaselineGrant` asserting the port row's kind, the feature row's presence, the empty
  mapsource baseline and the 15-file ceiling. Verify: it fails before the declaration row is added
  (`evidence/red-MapsourceSplitTest.xml`, `tests="1" failures="1"`) and passes with it
  (`evidence/green-MapsourceSplitTest.xml`, `tests="1" failures="0"`).
  — Done. Red and green XMLs copied into `evidence/`; `architecture/structure.tsv` restored byte-for-byte after
  the red run (`sha256 678a9094054654abc646395bd79607caf1e915d2af22c4ea0ac86b8139f8dc1a`).
- [x] 3.2 `bash tools/loop/evidence-check.sh openspec/changes/mapsource-package-split --root .` — verify the
  change's pointers and evidence resolve before the archive.
  — Done. `evidence-check: PASS`.
