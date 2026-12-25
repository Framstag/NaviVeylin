# Design — the map-state half leaves com.naviveylin.platform.map

## D1 — One declared non-mirror-named platform row named after the domain

`com.naviveylin.platform.map` is declared `platform map concept,port,feature/map` and holds 44 production
files in one connected component (cohesion 0.864 against a bound of 0.85, issue #1637), with an extent grant
in `architecture/baseline.tsv` that only shrinks when the row is split. The ten state-half files are Android
and libosmscout bound: their imports include `androidx.lifecycle.ViewModel` and
`com.framstag.libosmscout.client.*`, and the package-structure rules forbid a `feature` row from importing an
Android type. They therefore belong to a `platform` row.

The single fix is a non-mirror-named platform row, `app  com.naviveylin.mapstate  platform  -  concept,port`,
beside the existing legacy platform rows (`com.naviveylin.data`, `com.naviveylin.location`,
`com.naviveylin.memory`, `com.naviveylin.mapsource`, `com.naviveylin.navigation`). The ten files move there
unchanged in behaviour; the row's package name names the domain, and the existing structure rules stay green
with no new baseline entry.

The two moved files that also reach `feature/share` — `MapCanvasViewModel.kt` and
`MapCanvasViewModelSearch.kt` — name their remaining `platform.map` dependency (`MapRenderer` and
`verifiedAreaFit`) fully qualified rather than importing it, so each keeps one mirror-named feature import and
the `hosts several features` rule reads the dependency without claiming the file hosts both `map` and `share`.

Alternatives eliminated:

- **Leave the files in `com.naviveylin.platform.map`.** Rejected: the row stays at 44 production files over
  the 15-file ceiling, the cohesion bound stays violated, and the state hub the other three child splits
  depend on stays mixed with the render surface and overlays.
- **Declare the new row `shell`.** Rejected: a ViewModel and the UI state it publishes are `platform` by
  the package-kind table in `guidelines/Structure.md`, and `shell` is for hosts that assemble several
  features; the split item's own test and the package kind both require `platform`.
- **Name the row `platform.mapstate`.** Rejected: `platform.map` and the remaining map files read the moved
  state declarations, and a mirror-named `platform/mapstate` would make them sibling platform packages, which
  `PLATFORM_IMPORTS_SIBLING_PLATFORM` forbids; a `feature/mapstate` row would also need exemptions for the
  Android and libosmscout imports of most of the ten files.
- **Split the state half across several new packages.** Rejected: the ten files are one connected hub of
  ViewModel extensions and its UI state; splitting them apart would move the boundary into the middle of the
  state holder and leave the child's 44 → 34 figure unmet.

## D2 — Scope of the move

The move is the ten production files listed in item #1661. No file is split, no class renamed and no
signature changed. The remaining `platform.map` sources keep their package; they import the moved declarations
where they read the state half. The unit tests stay in their source packages and import the moved
declarations, as the prior core mapsource split and map-source domain split did. `platform.map`'s
row-extent grant stays because the row still measures 34 production files; `mapstate` measures 10, under the
ceiling, with no exemption.

## Verification

- Red: `MapStateSplitTest#mapStateHalfLeavesPlatformMapForItsOwnDeclaredPackage` fails on HEAD because
  `com.naviveylin.mapstate` is not declared and the ten files still sit in `com.naviveylin.platform.map`
  (`evidence/red-MapStateSplitTest.xml`, `tests="1" failures="1"`).
- Green: the same case passes after the move and declaration, together with `StructureReportTest` and
  `SonarComplexityTest` (`evidence/green-MapStateSplitTest.xml` `tests="1" failures="0"`;
  `evidence/green-StructureReportTest.xml` `tests="3" failures="0"`;
  `evidence/green-SonarComplexityTest.xml` `tests="1" failures="0"`).
- Structure: the declaration's row count goes 59 → 60; `com.naviveylin.platform.map` drops from 44 to 34
  production files and keeps its row-extent grant; the new row holds 10 files with no exemption.
- Compilation: `:app:compileMobileDebugKotlin`, `:app:compileMobileDebugUnitTestKotlin`,
  `:auto:compileDebugKotlin`, `:auto:compileDebugUnitTestKotlin`, `:core:compileDebugKotlin` and
  `:core:compileDebugUnitTestKotlin` are green with the moved packages and rewritten imports.
- No spec delta: `skip_specs: true` in `.openspec.yaml`.

LOOP-ROUTE: guidelines/Structure.md §5
