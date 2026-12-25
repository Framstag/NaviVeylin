# Design — the map-canvas half leaves com.naviveylin.platform.map

## D1 — One declared non-mirror-named platform row named after the domain

`com.naviveylin.platform.map` is declared `platform map concept,port,feature/map` and held 44 production
files in one connected component (cohesion 0.864 against a bound of 0.85, issue #1637); the state, overlay
and search/address children (items #1661, #1664 and #1657) left 20. The fifteen canvas-half files are
Android-, Compose- and libosmscout-bound: their imports include `androidx.compose.*`, `android.graphics.*`
and `com.framstag.libosmscout.client.*`, and the package-structure rules forbid a `feature` row from
importing an Android type. They therefore belong to a `platform` row.

The single fix is a non-mirror-named platform row,
`app  com.naviveylin.mapcanvas  platform  -  concept,port,feature/map`, beside the remaining
`com.naviveylin.platform.map` row and the existing legacy platform rows. The fifteen files move there
unchanged in behaviour; the row's package name names the domain (`mapcanvas`), its feature column is `-` so
the mirror rule does not claim a `feature/mapcanvas` row, and the existing structure rules stay green with
no new baseline entry.

The `com.naviveylin.platform.map` row-extent grant is retired in the same change: the row falls from 20 to
5 production files, at or under the 15-file ceiling, so the grant goes stale the moment the split lands.
`guidelines/Structure.md` §5 requires that a migration delete the entries its move satisfies; the
outstanding-exemption figure drops from 7 to 6.

Alternatives eliminated:

- **Leave the files in `com.naviveylin.platform.map`.** Rejected: the row stays over the 15-file ceiling,
  the cohesion bound stays violated, and the render path stays mixed with the overlays and helpers the
  other child splits remove.
- **Declare the new row `shell`.** Rejected: every composable and the renderer's state-holding surface are
  `platform` by the package-kind table in `guidelines/Structure.md` §1, and `shell` is for hosts that
  assemble several features.
- **Name the row `platform.mapcanvas`.** Rejected: a mirror-named platform row requires a `feature/mapcanvas`
  row that does not exist, and a sibling platform package would trip `PLATFORM_IMPORTS_SIBLING_PLATFORM`
  because the moved files still import the remaining `platform.map` search dialogs and `platform.map` and
  `mapoverlay` import the moved renderer and mini map.
- **Split the canvas half across several new packages.** Rejected: the fifteen files are one render pipeline
  (screen, bands, renderer, render path, follow blit, tile cache, mini map) and the item's own split names
  them as one child; splitting them again would move the boundary into the middle of the frame mechanism.

## D2 — Scope of the move

The move is the fifteen production files listed in item #1662. No file is split, no class renamed and no
signature changed. The remaining `platform.map` sources keep their package and import the moved declarations
where they read them (the overlays, search dialog and location sheet use `MiniMap`, `MapRenderer`,
`verifiedAreaFit`); the moved sources import the remaining `platform.map` search declarations they still
need, import the `mapoverlay` declarations they read, and keep `mapstate` as their state dependency. The
unit tests stay in their source packages and import the moved declarations, as the prior mapstate, core
mapsource and map-source domain splits did. `platform.map`'s row-extent grant is retired because the row now
measures 5 production files, below the ceiling; `mapcanvas` measures 15, at the ceiling, with no exemption.

## Verification

- Red: `MapCanvasSplitTest#mapCanvasHalfLeavesPlatformMapForItsOwnDeclaredPackage` fails on HEAD because
  `com.naviveylin.mapcanvas` is not declared and the fifteen files still sit in
  `com.naviveylin.platform.map` (`evidence/red-MapCanvasSplitTest.xml`, `tests="1" failures="1"`).
- Green: the same case passes after the move and declaration, together with `StructureReportTest`,
  `SonarComplexityTest`, `MapStateSplitTest` and `MapOverlaySplitTest`
  (`evidence/green-MapCanvasSplitTest.xml` `tests="1" failures="0"`;
  `evidence/green-StructureReportTest.xml` `tests="3" failures="0"`;
  `evidence/green-SonarComplexityTest.xml` `tests="1" failures="0"`;
  `evidence/green-MapStateSplitTest.xml` `tests="1" failures="0"`;
  `evidence/green-MapOverlaySplitTest.xml` `tests="1" failures="0"`).
- Structure: the declaration's row count goes 62 → 63; `com.naviveylin.platform.map` drops from 20 to 5
  production files and its row-extent grant is retired, so the outstanding-exemption figure drops 7 → 6;
  the new row holds 15 files with no exemption.
- Compilation: `:app:compileMobileDebugKotlin`, `:app:compileMobileDebugUnitTestKotlin` and
  `:architecture:compileTestKotlin` are green with the moved packages and rewritten imports.
- No spec delta: `skip_specs: true` in `.openspec.yaml`.

LOOP-ROUTE: guidelines/Structure.md §5
