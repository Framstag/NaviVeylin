# Tasks — an installed map row shows its update and transfer

LOOP-ROUTE: guidelines/UI.md §10

## 1. Red case on HEAD

- [x] 1.1 Keep the screen-level Compose case `MapManagerInstalledUpdateRowTest` and run it on HEAD before the
  production change: `./gradlew :app:testMobileDebugUnitTest --tests
  "com.naviveylin.platform.mapmanager.MapManagerInstalledUpdateRowTest"`. Verify: XML tests="4" failures="4"
  errors="0", timestamp 2026-12-29T10:34:09.807Z, retained as
  `evidence/red-TEST-MapManagerInstalledUpdateRowTest.xml`. The first process's copy imported a non-existent
  Compose `onNode` symbol; that import was removed before the red run, and the cancel assertion was rewritten
  to observe the real `cancelledUpdates` set.

## 2. Presentation join and resources

- [x] 2.1 Add `installed_update_available` to `app/src/main/res/values/strings.xml` and the German
  translation to `app/src/main/res/values-de/strings.xml`. Verify:
  `./gradlew :app:testMobileDebugUnitTest --tests "*GermanTranslationCompletenessTest*"` passed with the
  affected map-manager cases.
- [x] 2.2 Join `updatesState.updates` and `uiState.updateTransfers` into the installed tree rows by directory
  name in `MapManagerScreen.kt`; show the localized name, the update badge with size, and the live percent
  with a cancel action tagged `installed-row-<directory>-cancel` that calls `viewModel.cancelUpdate`.
- [x] 2.3 Pass the localized label map to `ActiveDownloadsSection`/`UpdateDownloadRow` (test tag
  `update-download-<directory>` stays directory-based) and add the transfer percent to `UpdateRow`'s
  `Transferring` branch in `MapUpdatesSection.kt`. Update the stale "one transfer is presented once"
  comments in `MapManagerState.kt` and `MapUpdatesSection.kt`.
- [x] 2.4 Run `./gradlew :app:testMobileDebugUnitTest --tests
  "com.naviveylin.platform.mapmanager.MapManagerInstalledUpdateRowTest"` and the affected map-manager cases
  (`MapUpdatesSectionTest`, `MapManagerScreenOrderingTest`, `MapManagerInstalledRowSourceComposeTest`,
  `MapManagerStaleNoticeComposeTest`). Verify: XML tests="4" failures="0" timestamp="2026-12-29T10:37:03.185Z"
  and affected cases BUILD SUCCESSFUL in 57s; XMLs retained in `evidence/` and the item directory.

## 3. Falsification and completion

- [x] 3.1 Revert-check — ran 2026-12-29: with one mutation removing the installed-row update join
  (`update = null`), `MapManagerInstalledUpdateRowTest#installedRowShowsLocalizedNameAndUpdateBadge` failed at
  the badge assertion (XML tests="4" failures="1" timestamp="2026-12-29T10:40:28.644Z", retained as
  `evidence/mutation-TEST-MapManagerInstalledUpdateRowTest.xml`); restored byte-for-byte and re-ran with
  `--rerun-tasks` → tests="4" failures="0", 122 actionable tasks: 122 executed, timestamp="2026-12-29T10:44:27.054Z"
  (`evidence/green-forced-TEST-MapManagerInstalledUpdateRowTest.xml`).
- [x] 3.2 Ran `bash tools/loop/evidence-check.sh openspec/changes/fix-an-installed-row-shows-its-update-and-transfer --root .`
  from the change root: PASS (C1-C6). The delta's capability id `map-updates` is already classified in
  `tools/feature-list/specs.json` (area `offline-maps`, userVisible true, surfaces `phone`).
- [x] 3.3 Archive the change with its delta (`openspec archive --yes`) and leave the archived tree for the
  run's gate.
