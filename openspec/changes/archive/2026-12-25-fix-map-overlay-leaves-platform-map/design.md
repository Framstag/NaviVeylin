# Design — the map-overlay half leaves com.naviveylin.platform.map

## D1 — One declared non-mirror-named platform row named after the domain

`com.naviveylin.platform.map` is declared `platform map concept,port,feature/map` and holds 34 production
files on this tree, still over the 15-file extent ceiling after the state split (item #1661) and covered by
the existing `row app com.naviveylin.platform.map row-extent platform-map-split` grant. The fourteen overlay,
control and input files are Android and Compose bound, so they belong to a `platform` row.

The single fix is a non-mirror-named platform row, `app  com.naviveylin.mapoverlay  platform  -  concept,port`,
beside the existing legacy platform rows (`com.naviveylin.data`, `com.naviveylin.location`,
`com.naviveylin.memory`, `com.naviveylin.mapsource`, `com.naviveylin.mapstate`,
`com.naviveylin.navigation`). The fourteen files move there unchanged in behaviour; the row's package name
names the domain, and the existing structure rules stay green with no new baseline entry.

The row's name is `mapoverlay`, not `platform.mapoverlay`, because a mirror-named platform row would need a
matching `feature/mapoverlay` row and would be the sibling of `platform.map`, which
`PLATFORM_IMPORTS_SIBLING_PLATFORM` forbids: the moved files and the remaining map files read each other
both ways.

Alternatives eliminated:

- **Leave the files in `com.naviveylin.platform.map`.** Rejected: the row stays at 34 production files over
  the 15-file ceiling and the overlay subject stays mixed with the map render surface.
- **Declare the new row `shell`.** Rejected: Compose overlays and controls are platform UI, and the
  `platform` kind is what the package-kind table in `guidelines/Structure.md` assigns to Android-bound screen
  parts.
- **Put `CarSessionIndicator` and `CarSessionSurface` in a car package instead.** Rejected: both are Compose
  composables drawn over the phone's map by `MapCanvasScreenChromeBand` in `platform.map`; the car's own
  surface lives in the `:auto` module. Moving them to a new package would create a row for two files with no
  distinct boundary, so this child makes no second split and records the residue decision here.

## D2 — Scope of the move

The move is the fourteen production files listed in item #1664. No file is split, no class renamed and no
signature changed. The remaining `platform.map` sources keep their package; they import the moved
declarations where they read the overlay half. The unit tests stay in their source packages and import the
moved declarations, as the prior state, mapsource and map-source domain splits did. `platform.map`'s
row-extent grant stays because the row still measures 20 production files; `mapoverlay` measures 14, under
the ceiling, with no exemption.

## Verification

- Red: `MapOverlaySplitTest#mapOverlayHalfLeavesPlatformMapForItsOwnDeclaredPackage` fails on HEAD because
  `com.naviveylin.mapoverlay` is not declared and the fourteen files still sit in
  `com.naviveylin.platform.map` (`evidence/red-MapOverlaySplitTest.xml`, `tests="1" failures="1"`).
- Green: the same case passes after the move and declaration, together with `StructureReportTest` and
  `MapStateSplitTest` (`evidence/green-MapOverlaySplitTest.xml` `tests="1" failures="0"`;
  `evidence/green-StructureReportTest.xml` `tests="3" failures="0"`;
  `evidence/green-MapStateSplitTest.xml` `tests="1" failures="0"`).
- The app's main and unit-test sources compile (`:app:compileMobileDebugUnitTestKotlin`), and the gate runs
  the three modules' suites and `:app:assembleMobileDebug`.
