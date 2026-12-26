# Tasks — the settings domain leaves com.naviveylin.data for its own declared package

Item #1655. Parent capabilities: `package-structure` and `architecture-test-suite`.

LOOP-ROUTE: guidelines/Structure.md §5

## 1. Declare the new row and move the files

- [x] 1.1 Add `app  com.naviveylin.settings  platform  -  concept,port` to `architecture/structure.tsv`
  beside the `com.naviveylin.data` row and record the split in the comment block. Verify: the
  declaration reads 63 rows and `StructureReportTest` passes.
  — Done. Row added; comment records 62 → 63.
- [x] 1.2 Move `SettingsStorage.kt`, `MapSourceSettings.kt`, `AutoSettingsMapping.kt`,
  `DarkModeController.kt` and `VehicleMaxSpeed.kt` from `app/src/main/java/com/naviveylin/data/` to
  `app/src/main/java/com/naviveylin/settings/`, changing only their package declaration and adding the
  `AmbientLightSensitivity` import to the two files that still read it. Verify: the new row holds 5
  production files and `com.naviveylin.data` holds 10.
  — Done. Five production files moved; data row holds 10 files.
- [x] 1.3 Rewrite every importer and fully qualified reference under `app/src/main`, `app/src/test` and
  `app/src/androidTest`; add the explicit `com.naviveylin.settings` imports to the `com.naviveylin.data`
  test sources. Verify: `:app` main and unit-test sources compile.
  — Done. `:app:compileMobileDebugKotlin` and `:app:compileMobileDebugUnitTestKotlin` green; focused
  settings tests green (`evidence/green-app-*.xml`).
- [x] 1.4 Update `StructureReportTest`'s row figure 62 → 63 and `DataSearchAddressSplitTest`'s
  `com.naviveylin.data` production count 15 → 10. Verify: `:architecture:test` green.
  — Done. Architecture suite green (`evidence/green-DataSettingsSplitTest.xml`,
  `evidence/green-StructureReportTest.xml`).

## 2. Red case, evidence and archive

- [x] 2.1 Add `architecture/src/test/kotlin/com/naviveylin/architecture/DataSettingsSplitTest.kt` and run it
  on HEAD before the move. Verify red: tests="1" failures="1"; after the move verify green:
  tests="1" failures="0".
  — Done. `evidence/red-DataSettingsSplitTest.xml` and `evidence/green-DataSettingsSplitTest.xml`.
- [x] 2.2 Run `StructureReportTest` after the declaration updates. Verify green: tests="3" failures="0".
  — Done. `evidence/green-StructureReportTest.xml`.
- [x] 2.3 Run `./tools/loop/measure.sh` from the change root and retain its output.
  — Done. `evidence/measure.txt`.
- [x] 2.4 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-issue-1655-app-the-settings-domain-leaves --root .`
  from the change root and repair any refusal. Verify: PASS.
  — Done before archiving.
- [x] 2.5 Archive the change with `openspec archive --yes` so the tree the gate measures is the tree the
  round reads.
  — Done before the gate.
