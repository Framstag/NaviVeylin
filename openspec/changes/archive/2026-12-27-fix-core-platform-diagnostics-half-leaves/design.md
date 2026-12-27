# Design — the diagnostics platform half leaves com.naviveylin.core.platform

## D1 — One non-mirror-named platform row named after the domain it serves

`com.naviveylin.core.platform` is declared `platform -` and holds 15 production files, at the
`ROW_EXTENT_CEILING` of 15 (`DeclarationRules.ROW_EXTENT_CEILING`). The `package-flat` sensor measures the
largest same-package connected component over that row and finds 3 of 15 — 0.200 against the 0.6 bound — so
the row is a namespace, not a package.

The three files that form the Android edge of the diagnostics concept are `AndroidDiagnosticsPlatform.kt`,
`DiagnosticsLogInit.kt` and `DiagnosticsShare.kt`. They are the platform half of `com.naviveylin.core.diagnostics`
(item #1050), which is a `concept` row and may import no Android type, so they cannot go back into it. The
single fix is a non-mirror-named `platform` row beside it, `core  com.naviveylin.core.diagnostics.platform
platform  -  concept,port`, holding the three files unchanged.

The name is `core.diagnostics.platform`, not `core.platform.diagnostics`: `isMirrorNamed` is true when the
second-to-last segment is `platform` (`DeclarationRules`), and the project names a new platform row after the
domain it serves (`core.mapsource.port` is the port half of `core.mapsource`). The row's `feature` column is
`-`, so the mirror rule (`platform/<name>` ↔ `feature/<name>`) is silent on it, and the moved files import
only `com.naviveylin.core.diagnostics` and the Android framework, so `PLATFORM_IMPORTS_SIBLING_PLATFORM` is
not reached either.

Leaving `com.naviveylin.core.platform` with 12 production files puts it under the 15-file flat floor, which
the sensor's own design states is where a share "says nothing" (`tools/sensors/metrics/package-cohesion.sh`),
and gives the diagnostics concept's Android edge a declared row of its own.

Alternatives eliminated:

- **Leave the three files in `com.naviveylin.core.platform`.** Rejected: the row stays at 15 files, the
  `package-flat` condition keeps firing, and the diagnostics concept's Android edge keeps no row of its own.
- **Declare the new row `concept` and move the files into `com.naviveylin.core.diagnostics`.** Rejected: a
  `concept` file imports no `android.*` type (`guidelines/Structure.md` §1); all three files name Android
  types, which is why the split of item #1050 left them in a platform package.
- **Name the new row `com.naviveylin.core.platform.diagnostics`.** Rejected: that is mirror-named, so it is
  the sibling of `com.naviveylin.core.platform` under the name shape, and the project's migrations name a
  platform row after the domain (`fix-map-overlay-leaves-platform-map` D1).
- **Split off the render or the auto/car component instead.** Rejected: those components are reached by 25–81
  files each in `:app`, `:auto` and `:core`, where the diagnostics half is reached by four; the same
  cohesion fix at a far larger blast radius.

## Blast radius and rollback

`:core` main sources: 3 files moved, no signature and no behaviour changed. `:app` main and androidTest
sources: 2 files, import lines only. `:architecture` test sources: one new case and one figure. No baseline
entry is added or removed, and `architecture/structure.tsv` gains one row and one comment line where it has
65. Rollback is reverting the move: the three files return to `com.naviveylin.core.platform`, the row is
removed, and no other tree depends on the new row.

## What the suite cannot prove

The cohesion sensor itself is not part of the gate; the red case asserts the tree the declaration must
describe (the new row, the three files in it, and `core.platform` under the flat floor), and
`StructureReportTest` asserts the check passes on that tree.
