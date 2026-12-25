# Design — the map-source domain leaves com.naviveylin.data

## D1 — One declared platform row named after the domain

`com.naviveylin.data` is declared `platform - concept,port` and holds 30 production files across several
domains. The nine map-source files are Android- and libosmscout-bound: they import `android.content.Context`,
`android.util.Log`, `com.framstag.libosmscout.client.*`, `com.naviveylin.core.runtime` and
`com.naviveylin.core.mapsource`. A `feature` row is forbidden to import Android types, upward packages or
another feature, so a `feature/mapsource` row would need exemptions for most of the nine files and would grow
the ratchet. A mirror-named `platform/mapsource` row would also make `com.naviveylin.platform.mapmanager`
import a sibling platform package, which the sibling-platform rule refuses.

The single fix is therefore a non-mirror-named platform row `app  com.naviveylin.mapsource  platform  -
concept,port`, beside the existing legacy platform rows (`com.naviveylin.location`, `com.naviveylin.memory`,
`com.naviveylin.navigation`). The nine files move there unchanged in behaviour; the declaration row's package
name names the domain, and the existing structure rules stay green with no new baseline entry.

Alternatives eliminated:

- **Add baseline exemptions for a `feature/mapsource` row.** Rejected: it would grow the ratchet for a
  migration that is supposed to shrink it, and the Android/native imports are the platform half by design.
- **Rename the package `platform/mapsource`.** Rejected: `platform.mapmanager` imports the moved types and
  would violate `platform imports sibling platform`; the mirror rule would also demand a `feature/mapsource`
  row the imports cannot satisfy.
- **Leave the files in `com.naviveylin.data`.** Rejected: the extent grant stays and the map-source mechanism
  remains in a package named after nothing.

## D2 — Scope of the move

The move is the nine production files listed in item #1656. `MapSourceSettings.kt` stays in
`com.naviveylin.data` for the settings child, as the item records; no file is split, no class renamed and no
signature changed. `StoredMapUpdate.kt` carries `MapCheckReport` and `MapUpdatesState`, so the whole file moves
with the other eight. Callers are re-pointed by import rewrite only; the unit tests stay in their source
packages and import the moved declarations, as the prior core mapsource split did.

## Verification

- Red: `DataMapsourceSplitTest#mapsourceDomainLeavesDataForItsOwnDeclaredPackage` fails on HEAD because
  `com.naviveylin.mapsource` is not declared and the nine files still sit in `com.naviveylin.data`
  (`evidence/red-DataMapsourceSplitTest.xml`, `tests="1" failures="1"`).
- Green: the same case passes after the move and declaration, together with `StructureReportTest`
  (`evidence/green-DataMapsourceSplitTest.xml` `tests="1" failures="0"`;
  `evidence/green-StructureReportTest.xml` `tests="3" failures="0"`).
- Structure: the declaration's row count goes 58 → 59; `com.naviveylin.data` drops from 30 to 21 production
  files and keeps its row-extent grant because it is still over the 15-file ceiling; the new row holds 9 files,
  under the ceiling, with no exemption.
- No spec delta: `skip_specs: true` in `.openspec.yaml`.

LOOP-ROUTE: guidelines/Structure.md §5
