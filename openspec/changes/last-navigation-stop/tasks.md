# Tasks — last-navigation-stop

## 1. Record, store and expiry

- [ ] 1.1 [spec: `last-navigation-stop` — A navigation stop records the last available fix] Add
  `LastNavigationStopRepository` in `app/src/main/java/com/naviveylin/searchaddress/` (record
  `lat`, `lon`, `accuracyMeters`, `stoppedAtMillis`, `name`; JSON file
  `filesDir/maps/last_navigation_stop.json`; atomic temp+rename; `Mutex`; `Dispatchers.Default` hook;
  `StateFlow`). Tests `LastNavigationStopRepositoryTest`: `aSecondStopReplacesTheFirstRecord`,
  `recordSurvivesRestart`, `recordWithinTwentyFourHoursIsOffered`.
- [ ] 1.2 [spec: `last-navigation-stop` — The stop record expires after 24 hours] Implement expiry in the
  repository: on load and on read compare `now - stoppedAt > 24h`, return no record and delete the stored
  file. Tests `LastNavigationStopRepositoryTest.recordOlderThanTwentyFourHoursIsDeleted` and
  `expiredRecordIsDeletedOnLoad`.
- [ ] 1.3 [spec: `last-navigation-stop` — The uncertainty radius is the fix's reported accuracy] Add the shared
  display composer: radius rounding (47 m -> 50 m), unknown accuracy -> 50 m fallback plus unknown-accuracy
  hint, shared date/time wording. Tests `LastNavigationStopDisplayTest.knownAccuracySetsRadiusAndRoundedText`,
  `unknownAccuracyFallsBackToFiftyMetresWithHint`, and `LastNavigationStopLabelsTest.phoneAndCarUseTheSameWording`.
- [ ] 1.4 [spec: `last-navigation-stop` — A navigation stop records the last available fix] Wire recording
  into `NavigationEngine.stopNavigation()` before `_state.value` / `_positionFlow.value` are cleared: use the
  last `NavigationPosition` (fix gap) or fall back to `destLat`/`destLon` with unknown accuracy; launch the
  repository write off the main thread; expose the record to both modules via the existing `:core` port + app
  DI seam. Tests `LastNavigationStopRecordingTest.explicitStopRecordsTheLastFix`,
  `stopAfterFixGapUsesLastAvailableFix`, `noFixFallsBackToDestinationPoint`, `diagnosticsCarryNoCoordinate`.
- [ ] 1.5 [spec: `last-navigation-stop` — Diagnostics name the stop record without coordinates]
  Coordinate-free diagnostics line: record present, age in hours, radius in metres; verify no latitude or
  longitude reaches it in `LastNavigationStopRecordingTest.diagnosticsCarryNoCoordinate`.
- [ ] 1.6 Revert-check recording: mutate `stopNavigation()` to skip the repository write; confirm
  `LastNavigationStopRecordingTest.explicitStopRecordsTheLastFix` fails; restore; re-run forced green
  (`-PforceTests --no-build-cache`).
- [ ] 1.7 Revert-check expiry: mutate the 24 h predicate (or delete call); confirm
  `LastNavigationStopRepositoryTest.recordOlderThanTwentyFourHoursIsDeleted` fails; restore; re-run forced
  green.
- [ ] 1.8 Revert-check unknown-accuracy fallback: mutate the unknown branch to store 0/no hint; confirm
  `LastNavigationStopDisplayTest.unknownAccuracyFallsBackToFiftyMetresWithHint` fails; restore; re-run forced
  green.

## 2. Android Auto session end and car surface

- [ ] 2.1 [spec: `auto/navigation-view` — Navigation ends when the car session ends] Replace the
  after-arrival predicate (`endNavigationAfterArrival` in `NavigationSessionSeams.kt`) with an unconditional
  session-end stop called from `NavigationSession.onDestroy`, keeping the host teardown ordering and the
  guarded-call confinement. Update `SessionEndArrivalDecisionTest`: `sessionEndBeforeArrivalEndsNavigation`,
  `sessionEndAfterArrivalEndsNavigation`, `arrivalAloneDoesNotEndNavigation`, `sessionEndWithNoNavigationIsANoOp`,
  `aThrowingStopDoesNotEscapeTheLifecycleCallback`, `theDecisionLineNamesTheOutcomeWithoutACoordinate`.
- [ ] 2.2 [spec: `last-navigation-stop` — A navigation stop records the last available fix; The stop record is
  shared and survives restarts] Add the session-end recording case
  `auto: NavigationSessionLastStopTest.sessionEndBeforeArrivalRecordsTheStop` and
  `SearchScreenLastStopTest.phoneRecordedStopIsOfferedOnCar`.
- [ ] 2.3 Revert-check session end: mutate the session-end predicate back to after-arrival only; confirm
  `SessionEndArrivalDecisionTest.sessionEndBeforeArrivalEndsNavigation` fails; restore; re-run forced green.
- [ ] 2.4 [spec: `last-navigation-stop` — The stop is offered as a search suggestion on Android Auto] Add the
  car row in `SearchScreenMapper` (name, date/time, radius wording, unknown hint) and `SearchScreen` empty
  query wiring; tap opens `DetailsScreen`. Tests `SearchScreenMapperTest.buildLastStopRow_carriesNameDateAndRadius`,
  `buildLastStopRow_unknownAccuracyShowsHint`, `SearchScreenLastStopTest.rowShownOnEmptyQuery`,
  `rowHiddenWhenRecordExpired`, `typingReplacesRowAndClearingRestores`, `rowTapOpensDetails`.
- [ ] 2.5 [spec: `last-navigation-stop` — The uncertainty radius is the fix's reported accuracy] Draw the
  radius circle in the car `DetailsScreen` preview; test
  `auto: DetailsScreenLastStopTest.previewShowsCircleOfStoredRadius`.
- [ ] 2.6 Revert-check car row expiry: mutate the car empty-query row to ignore the 24 h check; confirm
  `SearchScreenLastStopTest.rowHiddenWhenRecordExpired` fails; restore; re-run forced green.

## 3. Phone surface

- [ ] 3.1 [spec: `search-dialog` — Places mode suggestions] Wire the live stop record into the phone search
  state (`MapCanvasViewModel`, read on dialog open so expiry is applied), keeping the existing suggestion test
  cases green: `SearchPanelComposeTest.emptyQueryShowsAllSuggestionSources` (new combined case),
  `historyEntryHiddenWhileTyping`, `historyEntryRestoredOnClear`, `currentLocationRowHiddenWithoutGps`.
- [ ] 3.2 [spec: `last-navigation-stop` — The stop is offered as a search suggestion on the phone] Add the
  last-stop row in `SearchDialog.SuggestionsSection` above the favorite rows (name, date/time, radius wording,
  unknown hint); tap opens the details sheet with Show and Navigate via the favorite-selection path. Tests
  `SearchPanelComposeTest.lastStopRowShownOnEmptyQuery`,
  `lastStopRowHiddenWhileTypingAndRestoredOnClear`, `lastStopRowCarriesNameDateAndRadius`,
  `lastStopRowSitsAboveFavorites`, `lastStopRowOpensDetails`, `lastStopRowAbsentWithoutRecord`,
  `carRecordedStopIsOfferedOnPhone`.
- [ ] 3.3 [spec: `last-navigation-stop` — The uncertainty radius is the fix's reported accuracy] Draw the
  radius circle on the phone map/details for the shown stop; test
  `app: LastNavigationStopOverlayTest.circleUsesTheStoredRadius`.
- [ ] 3.4 Revert-check phone row expiry: mutate the phone filter to show an expired record; confirm
  `SearchPanelComposeTest.lastStopRowAbsentWithoutRecord` fails; restore; re-run forced green.

## 4. Guidelines and declaration checks

- [ ] 4.1 [spec: `last-navigation-stop` — Both surfaces word the stop from shared labels] Update the
  guidelines that name suggestion sources and personal-data retention: `guidelines/UIPhone.md` §6a (empty
  Places-query suggestions include the last-stop row), `guidelines/UICar.md` §6b (car empty-query rows include
  it), `guidelines/Regulatory.md` §3 (location personal data: 24-hour stop record and its deletion).
- [ ] 4.2 Run `bash tools/check-glossary.sh` and `tools/look.sh`/structure checks as needed; declare any new
  domain term or fix any `drift`/`misplaced-term` the change introduces, and confirm the structure row set
  stays unchanged (no new package) or is declared in `architecture/structure.tsv`.

## 5. Verification

- [ ] 5.1 Compile and test affected modules: `./gradlew :app:testMobileDebugUnitTest
  :app:testAutomotiveDebugUnitTest :auto:testDebugUnitTest` (focused filters for the new/changed cases);
  confirm both flavors compile without warnings and existing tests pass (exclusion: none).
- [ ] 5.2 On-device phone (emulator): drive a route, stop navigation, open the search dialog, capture the row
  text (name, date/time, "within N m"), tap to details and verify Show/Navigate; screenshot + `pixel-check`
  verdict for the radius circle; record the numbers.
- [ ] 5.3 On-device car (AA/AAOS emulator or head unit): start navigation, end the session before arrival
  (unplug/destroy), confirm navigation stops on the phone and the car search empty-query row appears; tap to
  `DetailsScreen`, screenshot + `pixel-check` verdict for the preview circle; logcat shows no coordinate.
- [ ] 5.4 Full gate before completion: run the build-app and run-tests skills for both flavors and record the
  verdict and the revert-check evidence.
- [ ] 5.5 Run `bash tools/check-change-readiness.sh openspec/changes/last-navigation-stop` and
  `openspec validate last-navigation-stop --strict`; both SHALL pass before archive.
