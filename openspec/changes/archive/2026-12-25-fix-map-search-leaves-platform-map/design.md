# Design — the map-search surface leaves com.naviveylin.platform.map

## D1 — One declared non-mirror-named platform row named after the surface

`com.naviveylin.platform.map` is declared `platform map concept,port,feature/map` and holds 20 production
files after the map-state and map-overlay migrations (items #1661, #1664), over the 15-file ceiling with a
row-extent grant that only shrinks when the row is split. The five search-surface files are Compose-bound and reach Android types, so
their declared kind is `platform`.

The single fix is a non-mirror-named platform row,
`app  com.naviveylin.searchsurface  platform  -  concept,port,feature/map,feature/search`, beside the
existing legacy platform rows (`com.naviveylin.data`, `com.naviveylin.location`, `com.naviveylin.memory`,
`com.naviveylin.mapsource`, `com.naviveylin.mapstate`, `com.naviveylin.navigation`, `com.naviveylin.searchsurface`).
The name is not `platform.search` because `platform.map` still reads the search dialog and candidate picker
and `SearchDialogPoiResults` still reads `MiniMap` and `verifiedAreaFit` from `platform.map`: a mirror-named
`platform.search` would make the two sibling platform packages, which `PLATFORM_IMPORTS_SIBLING_PLATFORM`
forbids in both directions. `feature/search` already exists as `core.search` and owns the pure row text,
ranking and labels; these five files are the Compose side and nothing more.

Alternatives eliminated:

- **Leave the files in `com.naviveylin.platform.map`.** Rejected: the row stays at 20 production files over
  the 15-file ceiling, and the search surface keeps no package of its own.
- **Name the row `platform.search`.** Rejected: both directions between `platform.map` and `platform.search`
  are forbidden sibling-platform imports.
- **Declare the row `feature/search`.** Rejected: the five files import `androidx.compose.*` and
  `com.framstag.libosmscout.client.*`; a `feature` row is Android-free by rule.
- **Split the five files across several new packages.** Rejected: the dialog, its rows and the candidate
  picker answer one question and one package keeps the move attributable; the child's 20 → 15 figure puts
  the row at the ceiling on its own.

## D2 — Scope of the move

The move is the five production files listed in item #1663. No file is split, no class renamed and no
signature changed. The remaining `platform.map` sources keep their package; they import the moved
declarations where they call them (`MapCanvasScreenModalBands.kt`), and `ui.route.RoutePanelSearch` updates
its three imports. The unit tests stay in their source packages and import the moved declarations, as the
prior core mapsource split, map-source domain split and map-state split did. `platform.map` measures 15
production files after the move — at the 15-file ceiling — so its row-extent grant in
`architecture/baseline.tsv` is stale and is deleted; `searchsurface` measures 5, under the ceiling, with no
exemption.

## Verification

- Red: `MapSearchSplitTest#mapSearchHalfLeavesPlatformMapForItsOwnDeclaredPackage` fails on HEAD because
  `com.naviveylin.searchsurface` is not declared and the five files still sit in
  `com.naviveylin.platform.map` (`evidence/red-MapSearchSplitTest.xml`, `tests="1" failures="1"`).
- Green: the same case passes after the move and declaration, together with `StructureReportTest` and
  `MapStateSplitTest` (`evidence/green-MapSearchSplitTest.xml` `tests="1" failures="0"`;
  `evidence/green-StructureReportTest.xml` `tests="3" failures="0"`;
  `evidence/green-MapStateSplitTest.xml` `tests="1" failures="0"`;
  `evidence/green-MapOverlaySplitTest.xml` `tests="1" failures="0"`).
- Structure: the declaration's row count goes 62 → 63; `com.naviveylin.platform.map` drops from 20 to 15
  production files and its stale row-extent grant is deleted (6 outstanding exemptions remain); the new row
  holds 5 files with no exemption.
- Compilation and focused app tests: `:architecture:test`, `:app:compileMobileDebugKotlin`,
  `:app:compileMobileDebugUnitTestKotlin`, `:auto:compileDebugKotlin`, `:auto:compileDebugUnitTestKotlin`,
  `:core:compileDebugKotlin`, `:core:compileDebugUnitTestKotlin` and the focused `:app` unit tests for the
  moved surface are green.
- No spec delta: `skip_specs: true` in `.openspec.yaml`.
- Routing repair: `tools/doc-routes.json` routes the `Backlog.md` §3 open-container rule the base added
  without a glob, so `tools/check-rule-routes.sh` is green.

LOOP-ROUTE: guidelines/Structure.md §5
