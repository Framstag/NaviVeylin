# Proposal — the diagnostics platform half leaves com.naviveylin.core.platform

Item #1747. `LOOP-ROUTE: guidelines/Structure.md §5`.

## Why

Item #1747 reports that `com.naviveylin.core.platform` holds 15 production files whose largest same-package
connected component is 3 — a cohesion share of 0.200 against the `package-flat` bound of 0.6 — so the row is a
namespace rather than a package (`tools/sensors/metrics/package-cohesion.sh`; measured 0.200, 3 of 15, on
HEAD, `<share>\t<files>\t<members>\t<module>\t<package>` = `0.200\t15\t3\tcore\tcom.naviveylin.core.platform`).

The root cause is one mechanism: the Android-bound half of the diagnostics concept (`core.diagnostics`, item
#1050) was gathered into `com.naviveylin.core.platform` because no diagnostics platform row existed to hold
it. The three adapters — `AndroidDiagnosticsPlatform.kt` (the `android.util.Log` mirror of
`DiagnosticsPlatform`), `DiagnosticsLogInit.kt` (`Context.configureDiagnosticsLog`) and `DiagnosticsShare.kt`
(`diagnosticsShareIntent`) — share one subject (the diagnostics concept's Android edge) but reference no
sibling in the namespace they were put in, so they contribute no edge to the platform package's graph.

The red case is
`architecture/src/test/kotlin/com/naviveylin/architecture/CorePlatformDiagnosticsSplitTest.kt#diagnosticsHalfLeavesCorePlatformForItsOwnDeclaredPackage`:
on HEAD it fails because `com.naviveylin.core.diagnostics.platform` is undeclared and the three files still
sit in `com.naviveylin.core.platform` (`evidence/red-CorePlatformDiagnosticsSplitTest.xml`, `tests="1"
failures="1"`).

## What Changes

- Move `AndroidDiagnosticsPlatform.kt`, `DiagnosticsLogInit.kt` and `DiagnosticsShare.kt` from
  `core/src/main/java/com/naviveylin/core/platform/` to
  `core/src/main/java/com/naviveylin/core/diagnostics/platform/`, and change their `package` declaration to
  `com.naviveylin.core.diagnostics.platform`.
- Declare `core  com.naviveylin.core.diagnostics.platform  platform  -  concept,port` in
  `architecture/structure.tsv`, and record the migration in the comment block. The row set goes 65 → 66 —
  one row split into two, not a row added.
- Rewrite the imports in every reader — `NaviVeylinApp`, `platform.about.AboutDialog`,
  `RouteRowCensusDeviceTest` and the `DiagnosticsPlatformTest` in the old package — so behaviour is
  unchanged.
- Update `StructureReportTest`'s declaration-row figure 65 → 66.

Impact: `:core` main sources (3 moved), `:app` main and androidTest sources (4 import lines), `:architecture`
test sources (one new case and one figure). The move changes no behaviour, so it is revertible by reverting
it; no baseline entry is created.

## Requirements

- `package-structure` — "A row's extent is bounded, and the grant to exceed it cannot outlive a split" and
  "An undeclared package fails by default".
- `architecture-test-suite` — "A green run reports what it verified".
