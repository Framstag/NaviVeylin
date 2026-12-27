# Tasks — the diagnostics platform half leaves com.naviveylin.core.platform

Item #1747. Parent capabilities: `package-structure` (*A row's extent is bounded, and the grant to exceed it
cannot outlive a split*, *An undeclared package fails by default*) and `architecture-test-suite` (*A green run
reports what it verified*).

LOOP-ROUTE: guidelines/Structure.md §5

## 1. Declare the new row and move the three files

- [x] 1.1 Add `core  com.naviveylin.core.diagnostics.platform  platform  -  concept,port` to
  `architecture/structure.tsv` beside the `com.naviveylin.core.platform` row, and record the migration in the
  comment block. Verify: the declaration reads 66 rows and `StructureReportTest`'s figure is updated 65 → 66.
- [x] 1.2 Move `AndroidDiagnosticsPlatform.kt`, `DiagnosticsLogInit.kt` and `DiagnosticsShare.kt` from
  `core/src/main/java/com/naviveylin/core/platform/` to
  `core/src/main/java/com/naviveylin/core/diagnostics/platform/`, and change their `package` declaration to
  `com.naviveylin.core.diagnostics.platform`. Verify: the three files sit in the declared row and
  `com.naviveylin.core.platform` holds 12 production files.
- [x] 1.3 Rewrite the imports in every reader — `app/src/main/java/com/naviveylin/NaviVeylinApp.kt`,
  `app/src/main/java/com/naviveylin/platform/about/AboutDialog.kt`,
  `app/src/androidTest/java/com/naviveylin/route/RouteRowCensusDeviceTest.kt` and
  `core/src/test/java/com/naviveylin/core/platform/DiagnosticsPlatformTest.kt`. Verify: the affected modules'
  sources compile.

## 2. The red case, and the tree it must describe

- [x] 2.1 Add
  `architecture/src/test/kotlin/com/naviveylin/architecture/CorePlatformDiagnosticsSplitTest.kt#diagnosticsHalfLeavesCorePlatformForItsOwnDeclaredPackage`:
  it asserts the new row exists and is `platform`, the three files sit in the new package, and
  `com.naviveylin.core.platform` holds fewer than 15 production files. Verify: it fails on HEAD
  (`evidence/red-CorePlatformDiagnosticsSplitTest.xml`) and passes once 1.1–1.2 land
  (`evidence/green-CorePlatformDiagnosticsSplitTest.xml`).
- [x] 2.2 Revert-check: remove the `com.naviveylin.core.diagnostics.platform` row from
  `architecture/structure.tsv` and confirm `CorePlatformDiagnosticsSplitTest#diagnosticsHalfLeavesCorePlatformForItsOwnDeclaredPackage`
  fails, then restore the row and re-run green with `--no-build-cache`.

## 3. Verify

- [x] 3.1 Run `./gradlew :architecture:test -PforceTests --no-build-cache` and `./gradlew
  :core:testDebugUnitTest :app:testDebugUnitTest -PforceTests --no-build-cache`. Verify: green.
- [x] 3.2 Run `./gradlew :app:assembleMobileDebug --no-build-cache`. Verify: the moved classes still compile
  in the app.
- [x] 3.3 Run `tools/check-openspec-hygiene.sh`, `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`,
  `tools/check-todo-references.sh` and `tools/check-case-names.sh`. Verify: each passes on the tree.
