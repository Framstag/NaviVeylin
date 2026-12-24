# Proposal — the mapsource package is split into its feature row and its port row

## Why

Item #1635 reports the `package-blob` sensor violation for `com.naviveylin.core.mapsource`: 20 of the
package's 20 production files are one connected component, a share of 1.000 where the row's bound is 0.85 under
`greater-than` (detected by `tools/sensors/metrics/package-cohesion.sh`).

The package holds both the port abstractions and the vocabulary the feature row speaks (`MapSource`,
`RepositoryFetcher`, `RepositoryFailure`, `RepositoryUrlPlanner` and the result/record types of the parsers) and
the parsers and services that consume them. Because the reference graph is read per declared row, every
same-package reference joins the same component, and `architecture/baseline.tsv` carries the two grants that let
that one row exist: the `row-extent` grant for `com.naviveylin.core.mapsource` (`architecture/baseline.tsv:94`
on the base) and ten `interface is a port` entries for files under that feature row. Both grants name the change
`mapsource-package-split` as their owner.

`guidelines/Structure.md` section 5 requires a migration to move packages without changing behaviour and to
delete the baseline entries its move satisfies; section 6 records that the suite cannot prove cohesion, so the
`package-blob` row's figure is the measurement of the fix.

## What Changes

- `architecture/structure.tsv`: the existing row `core  com.naviveylin.core.mapsource  feature  mapsource
  concept,port` stays, and one new row `core  com.naviveylin.core.mapsource.port  port  -  concept` is declared
  beside it (`architecture/structure.tsv:138` and `architecture/structure.tsv:139`). The row set goes 57 → 58 —
  one row split in two, not a package added.
- The interfaces and the types they speak move to `com.naviveylin.core.mapsource.port` in twelve files:
  - Whole files moved: `RepositoryFailure.kt`, `RepositoryFetcher.kt`, `MapSource.kt`,
    `RepositoryUrlPlanner.kt`.
  - Declarations extracted from the parser files: `BasemapManifest.kt`, `DatabaseMetadata.kt`,
    `DownloadPlan.kt`, `MapSourceMarker.kt`, `MapUpdateCheck.kt`, `RegionIndex.kt`, `RepositorySource.kt`,
    `StaleInstallCheck.kt`.
  The parsers and services stay in `com.naviveylin.core.mapsource`, which now holds 15 production files;
  `com.naviveylin.core.mapsource.port` holds 12.
- `FileVerifier` leaves `FileVerifier.kt` and joins its only consumer, `DatabaseDownloader.kt`
  (`core/src/main/java/com/naviveylin/core/mapsource/DatabaseDownloader.kt:207`), so the feature row stays at the
  ceiling of 15 production files without adding a third row.
- Every importer of the moved declarations is updated: the `:app` data, DI and map-manager sources and their
  tests, and the `:core` mapsource tests. No declaration changes its name, its members or its behaviour; the edit
  is the package/import lines (and the new `port` row and extracted declaration files).
- `architecture/baseline.tsv`: the eleven `mapsource-package-split` grants are deleted — the row-extent grant and
  the ten interface entries — and the comment block records the drop. The green structure check's
  outstanding-exemption figure falls 19 → 8.
- `architecture/src/test/kotlin/com/naviveylin/architecture/StructureReportTest.kt`: the green run's figures are
  updated to rows 58 and exemptions 8; the class's own green run is the evidence.
- `architecture/src/test/kotlin/com/naviveylin/architecture/MapsourceSplitTest.kt`: one new architecture case,
  `mapsourceSplitRetiresItsBaselineGrant`, asserts the port row is declared with kind `port`, the feature row
  remains, no baseline entry names `com.naviveylin.core.mapsource`, and the feature row measures at or below the
  15-file ceiling.

## Capabilities

### New Capabilities

none.

### Modified Capabilities

none — this is a migration that applies requirements already shipped in `openspec/specs/package-structure/spec.md`
(*A row's extent is bounded, and the grant to exceed it cannot outlive a split*, *An interface is a port*) and
`openspec/specs/architecture-test-suite/spec.md` (*The baseline is shrink-only*, *A green run reports what it
verified*). It adds no requirement and changes no contract: the delta is the tree, and the existing requirements
prove it through the structure check's own green run and the new tree case. No spec delta is written and
`skip_specs: true` is set in `.openspec.yaml`, because re-writing shipped sentences as a change-relative delta
would merge nothing at archive.

## Impact

- Declaration and ratchet: `architecture/structure.tsv`, `architecture/baseline.tsv`.
- Moved/added sources: `core/src/main/java/com/naviveylin/core/mapsource/port/*.kt` (twelve files: four moved and
  eight declaring the extracted port types), the eight parser/service files reduced to their remaining
  declarations, and `DatabaseDownloader.kt` receiving `FileVerifier`.
- Import updates in `app/src/main/java/com/naviveylin/data/*.kt`, `app/src/main/java/com/naviveylin/di/AppModule.kt`,
  `app/src/main/java/com/naviveylin/platform/mapmanager/*.kt`, and the matching `:app` and `:core` test sources.
- `architecture/src/test/kotlin/com/naviveylin/architecture/StructureReportTest.kt` — two figures and one
  comment; `architecture/src/test/kotlin/com/naviveylin/architecture/MapsourceSplitTest.kt` — the new case.
- No manifest, resource, Gradle or native-boundary change, and no runtime behaviour changes. Additive at the
  declaration level (one row split in two); not breaking at the source level because the moved types keep their
  names and members.
- Rollback: `git revert` of the one commit. The declaration, the baseline, the moved files and the imports move
  together, so a partial revert leaves the declaration and the packages disagreeing.
