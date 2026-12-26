# Design — the settings domain leaves com.naviveylin.data for its own declared package

## D1 — The settings files get their own platform row

`com.naviveylin.data` is a `platform`-kind row named after no domain and still holds 15 production
files on this base. The five settings files are Android- and libosmscout-bound
(`android.content.Context`, `android.util.Log`, `dagger.hilt`, `com.framstag.libosmscout.client`),
so their kind is `platform`. Three shapes were considered:

- **Move the five files into `com.naviveylin.feature.settings`.** Rejected: a `feature` row may not
  depend on Android types, and there is no `feature/settings` row in the declaration.
- **Leave the files in `com.naviveylin.data`.** Rejected: the row stays at the 15-file ceiling and the
  settings domain stays unnamed inside it.
- **Declare `app  com.naviveylin.settings  platform  -  concept,port` as a new row.** Chosen. The
  package name names the domain, is not `platform/<name>`, and carries feature `-` like the
  `com.naviveylin.data` row, so it makes no mirror claim. The row set goes 62 → 63 — one row added,
  none re-pointed.

## D2 — The move changes no declaration and no behaviour

The five production files move to `app/src/main/java/com/naviveylin/settings/` and change their
`package` line. Their top-level declarations keep their names and members. `SettingsStorage.kt` and
`DarkModeController.kt` add an explicit import of `com.naviveylin.data.AmbientLightSensitivity`, the
one type they still read from the `data` row; every importer under `app/src/main`, `app/src/test` and
`app/src/androidTest` is re-pointed to `com.naviveylin.settings`. The `data` test sources that used
the moved declarations by same-package visibility add the matching imports.

`StructureReportTest` counts the declaration rows 62 → 63, and `DataSearchAddressSplitTest`'s
`com.naviveylin.data` production count moves 15 → 10 because this later split is the one that takes
the remaining five settings files out. `architecture/baseline.tsv` needs no edit: the `data`
row-extent grant was removed by #1657 and the remaining exemption count stays 7.

## Blast radius

Package-private visibility is unchanged by the move because Kotlin `internal` is module-wide and all
moved files stay in `:app`. Compilation, the architecture suite and the focused settings suite are the
checks; no behaviour, persistence format or DI binding changes.

## Alternatives eliminated

Moving into an existing unnamed platform row would not reduce the `data` row or give the settings
domain a name; declaring a feature row would break the feature/Android rule. A new unnamed platform
row is the only shape that closes #1655 while keeping the structure checks green.

## Rollback

Revert the one commit; the declaration, moved files, imports and tests move together.
