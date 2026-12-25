# Proposal — the settings domain leaves com.naviveylin.data for its own declared package

LOOP-ROUTE: guidelines/Structure.md §5

## Why

Item #1655 reports that `com.naviveylin.data` still holds the settings domain among its unnamed
platform files. The map-source migration (#1656) and the search-and-address migration (#1657) already
landed on base commit `a43fed3331913f80f31793471de416462dcb6a9d`, so `com.naviveylin.data` holds 15
production files there — at the ceiling of 15. The five settings files are `SettingsStorage.kt`,
`MapSourceSettings.kt`, `AutoSettingsMapping.kt`, `DarkModeController.kt` and `VehicleMaxSpeed.kt`.
All five sit in the unnamed `app  com.naviveylin.data  platform  -  concept,port` row in
`architecture/structure.tsv`, and moving them leaves `com.naviveylin.data` at 10 production files,
below the ceiling.

**Red test:** `architecture/src/test/kotlin/com/naviveylin/architecture/DataSettingsSplitTest.kt`
(`settingsDomainLeavesDataForItsOwnDeclaredPackage`) fails on HEAD because the row is undeclared and
the five files sit in `com.naviveylin.data` — `evidence/red-DataSettingsSplitTest.xml`
(tests="1" failures="1"). After the move it passes — `evidence/green-DataSettingsSplitTest.xml`
(tests="1" failures="0").

**Owning capability and guideline:** `package-structure` (shipped spec); the migration pattern is
`guidelines/Structure.md` section 5 "Migrating one feature". Adding the package is one declaration row,
section 3 "Adding a package".

**Surface count (Phase A step 5):** `tools/look.sh '^import com\.naviveylin\.data\.(AppSettings|SettingsStorage|DarkModePreference|RenderMode|DarkModeController|resolveDarkPresentation|selectedMapSource|withSelectedMapSource|toAutoSettings|toAppSettings|maxSpeedKmhFor|routingProfileFor|clampLongPressTimeoutMs|migrateLegacySettings)\b' --path app/src --files`
lists 255 matches in 139 files that import the moved declarations, plus the `com.naviveylin.data`
test sources that shared the package and need explicit imports.

## What Changes

**Type:** Additive — files move package; no behaviour or API surface changes. No spec delta is written and
`skip_specs: true` is set in `.openspec.yaml`.

**Affected files:**
- `architecture/structure.tsv` — add the `com.naviveylin.settings` platform row and record the split
  62 → 63.
- Five main source files move `data/ -> settings/`, changing only their package declaration and adding the
  `com.naviveylin.data.AmbientLightSensitivity` import where the moved settings file still reads that
  domain type.
- Import and reference updates under `app/src/main`, `app/src/test` and `app/src/androidTest` for the
  moved declarations, including the `com.naviveylin.data` test sources that previously saw them by
  same-package visibility.
- `architecture/src/test/kotlin/com/naviveylin/architecture/DataSettingsSplitTest.kt` — new architecture
  case; `StructureReportTest.kt` — row count 62 → 63; `DataSearchAddressSplitTest.kt` — the `data`
  production count 15 → 10 after this later split.

**Rollback:** revert the one commit; the declaration, moved files, imports and tests move together.

**Surfaces:** Phone, Auto (the settings store and mapping are shared).
