# Tasks — a source switch replaces the previous source's listing and update state

LOOP-ROUTE: guidelines/Design.md §3

## 1. Red case on HEAD

- [x] 1.1 Keep `MapManagerSourceSwitchResetTest` and run it on HEAD before the production change:
  `./gradlew :app:testMobileDebugUnitTest --tests "com.naviveylin.platform.mapmanager.MapManagerSourceSwitchResetTest"`.
  Verify: XML `tests="2" failures="2" errors="0" timestamp="2026-12-29T11:44:00.337Z"`, retained as
  `evidence/red-TEST-MapManagerSourceSwitchResetTest.xml`. Both cases failed on HEAD:
  `switchToRepositoryClearsProviderListing` (provider entry remained) and
  `switchToRepositoryResetsUpdateStateAndChecksNewSource` (previous failure stayed).

## 2. Production fix

- [x] 2.1 Clear `availableEntries`, `repositoryLeaves`, `repositoryRegionLabels` and `leafMetadata` in
  `MapManagerViewModel.applySourceSwitch` (`MapManagerViewModel.kt:738`) and call
  `mapUpdates.onSourceSwitched()` (`MapManagerViewModel.kt:747`).
- [x] 2.2 Add `MapUpdates.onSourceSwitched()` (`MapUpdates.kt:139`): under `checkMutex.withLock`, clear the
  published state and the persisted `mapUpdateCheckAt`/`mapUpdates`, then run `runCheckLocked()`
  (`MapUpdates.kt:163`) against the new source.
- [x] 2.3 Run the new case and affected cases:
  `./gradlew :app:testMobileDebugUnitTest --tests "com.naviveylin.platform.mapmanager.MapManagerSourceSwitchResetTest" --tests "com.naviveylin.data.MapUpdatesTest" --tests "com.naviveylin.platform.mapmanager.MapManagerSourceSwitchPlanTest" --tests "com.naviveylin.platform.mapmanager.MapManagerRepositoryTreeTest" --tests "com.naviveylin.platform.mapmanager.MapManagerInstalledUpdateRowTest" -PforceTests --no-build-cache`.
  Verify: `MapManagerSourceSwitchResetTest` XML `tests="2" failures="0" errors="0" timestamp="2026-12-29T11:52:44.838Z"`;
  `MapUpdatesTest` `tests="18" failures="0" errors="0"`;
  `MapManagerSourceSwitchPlanTest` `tests="9" failures="0" errors="0"`;
  `MapManagerRepositoryTreeTest` `tests="11" failures="0" errors="0"`;
  `MapManagerInstalledUpdateRowTest` `tests="4" failures="0" errors="0"`. XMLs retained in `evidence/` and
  the item directory.

## 3. Falsification and completion

- [x] 3.1 Revert-check (listing invariant): mutated `MapManagerViewModel.kt:741` to keep
  `it.availableEntries` instead of clearing it; `switchToRepositoryClearsProviderListing` failed at
  `no entry of the previous source remains` (XML `tests="2" failures="1" timestamp="2026-12-29T11:50:29.288Z"`,
  retained as `evidence/mutation-listing-TEST-MapManagerSourceSwitchResetTest.xml`); restored
  byte-for-byte and forced green with `-PforceTests --no-build-cache` → `tests="2" failures="0"`,
  timestamp `2026-12-29T11:51:16.288Z` (`evidence/green-listing-TEST-MapManagerSourceSwitchResetTest.xml`).
- [x] 3.2 Revert-check (update-state invariant): commented out `mapUpdates.onSourceSwitched()`;
  `switchToRepositoryResetsUpdateStateAndChecksNewSource` failed at
  `the previous source's failure is cleared expected null, but was:<TransportFailed(cause=offline)>`
  (XML `tests="2" failures="1" timestamp="2026-12-29T11:51:56.100Z"`, retained as
  `evidence/mutation-update-TEST-MapManagerSourceSwitchResetTest.xml`); restored byte-for-byte and forced
  green → `tests="2" failures="0"`, timestamp `2026-12-29T11:52:44.838Z`
  (`evidence/green-TEST-MapManagerSourceSwitchResetTest.xml`).
- [x] 3.3 Ran `bash tools/loop/evidence-check.sh openspec/changes/fix-source-switch-resets-listing-and-update-state --root .`
  from the change root: PASS (C1-C6). The delta's capability id `map-source-selection` is already classified
  in `tools/feature-list/specs.json` (area `offline-maps`, userVisible true, surfaces `phone`, `car`).
- [x] 3.4 Archive the change with its delta (`openspec archive --yes`) and leave the archived tree for the
  run's gate.
