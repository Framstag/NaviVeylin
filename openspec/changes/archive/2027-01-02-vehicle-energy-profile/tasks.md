# Tasks — vehicle-energy-profile

## 1. Core model, storage and the structure row

- [x] 1.1 Add the package `com.naviveylin.core.vehicle` — `VehicleProfile` (`@Serializable`: id, label,
      energy kind, AC plug type + min kW, DC plug type + min kW, optional model identity) and the two plug
      enums partitioned by AC/DC class — and its row in `architecture/structure.tsv`.
      *Verification*: `./gradlew :architecture:test` (or the architecture task) lists no unclassified
      package; the structure self-test still passes.
      *Spec*: `vehicle-profile` — "A vehicle profile carries an energy kind and two plug slots", "Each
      plug slot offers only its socket class's four types".

- [x] 1.2 Add `VehicleProfileTest` covering the model and the settings round-trip: slot values, the
      `UNSET` / `COMBUSTION` gating of the slots, the default invariant (move, promote), the file
      round-trip, a file without the fields loading empty, an unknown key keeping the vehicles, and the
      AC/DC slot chooser sets.
      *Verification*: `./gradlew :core:test --tests "com.naviveylin.core.vehicle.*"`.
      *Cases*: `VehicleProfileTest#anElectricVehicleRoundTripsItsPlugSlots`,
      `#aCombustionVehicleHidesThePlugSlots`, `#anUnsetEnergyKindKeepsThePlugSlots`,
      `#theAcSlotOffersOnlyAcSocketTypes`, `#theDcSlotOffersOnlyDcSocketTypes`,
      `#selectingADefaultMovesTheMark`, `#removingTheDefaultLeavesAnotherDefault`,
      `#theVehicleListSurvivesAReload`, `#aFileWithoutVehicleFieldsLoadsEmpty`,
      `#anUnknownKeyKeepsTheStoredVehicles`.
      *Spec*: `vehicle-profile` — requirements 1 to 4.

- [x] 1.3 Add the vehicle fields to `AppSettings` (`SettingsStorage.kt`: vehicle list, default id,
      per-device bindings, auto-create flags), with the default-repair rule on load, and to the
      `AutoSettings` projection.
      *Verification*: `./gradlew :app:test --tests "com.naviveylin.data.AppSettingsTest"` stays green and a
      new case loads a file without the fields as an empty list.
      *Spec*: `vehicle-profile` — "The vehicle list round-trips through the settings file".

- [x] 1.4 Revert-check the default invariant: mutate the repair rule so removing the default leaves no
      default, run `#removingTheDefaultLeavesAnotherDefault` forced red, restore, forced green.
      *Verification*: red and green runs recorded with their timestamps (`revert-check` skill).
      *Spec*: `vehicle-profile` — "Exactly one vehicle is the default".

## 2. Phone: the "Fahrzeug" topic

- [x] 2.1 Add `SettingsTopic.VEHICLE` ("Fahrzeug") between Navigation & Route and Hints & Language, its
      table `ui/settings/specs/VehicleTopic.kt`, and the list + profile editor surface (label, energy
      kind, AC slot and min kW, DC slot and min kW, default mark, session mark).
      *Verification*: `./gradlew :app:test --tests "com.naviveylin.ui.settings.*"`.
      *Spec*: `settings-taxonomy` — "The settings root holds five topics and no deeper level";
      `vehicle-profile` — "The chosen vehicle is visible on both surfaces and on the diagnostics line".

- [x] 2.2 Update the two root-order cases to five topics and five entries:
      `SettingsSurfaceTest#theRootShowsFiveTopicsAndNoSettingRow` and
      `SettingsRegistryTest#theRootHoldsFiveTopicsInOrder`, and add
      `SettingsSurfaceTest#theVehicleTopicMarksDefaultAndSessionVehicle` (the root enumerates five topics
      and the topic page holds rows, not categories).
      *Verification*: `./gradlew :app:test --tests "com.naviveylin.ui.settings.*"`.

- [x] 2.3 Revert-check the slot partition: mutate the DC chooser to offer an AC type, run
      `#theDcSlotOffersOnlyDcSocketTypes` forced red, restore, forced green.
      *Verification*: red and green runs recorded.
      *Spec*: `vehicle-profile` — "Each plug slot offers only its socket class's four types".

- [ ] 2.4 On-device (phone AVD): create one vehicle, set it as the default, read the UI-dump geometry —
      the topic page lists the vehicle under its section, the default mark is on the chosen row, the AC
      and DC pickers show only their four types — and take a screenshot of the topic with the `pixel-check`
      verdict for the default mark being visible on the chosen row.
      *Verification*: dump excerpt, screenshot path and `pixel-check` verdict recorded with numbers.
      *Spec*: `vehicle-profile` — "The chosen vehicle is visible on both surfaces and on the diagnostics
      line".

## 3. Selection at car session start and on the phone

- [x] 3.1 Add the `CarModelSource` port and `VehicleSelection` in `core/vehicle`: model identity match,
      create-from-model, AAOS device binding (`ANDROID_ID`), projection one-time profile, below-API-3
      fallback, phone car-navigation default, bicycle/foot none, one diagnostics line
      `vehicle: selected id=… source=… label=…` (coordinate-free).
      *Verification*: `VehicleSelectionTest` with a fake model source;
      `./gradlew :core:test --tests "com.naviveylin.core.vehicle.*"`.
      *Cases*: `VehicleSelectionTest#aReadableModelMatchingAProfileSelectsIt`,
      `#anUnmatchedModelCreatesAndSelectsAProfile`, `#anUnreadableModelOnAaosUsesTheDeviceBinding`,
      `#anUnreadableModelOnProjectionUsesTheOneTimeProfile`, `#aHostBelowApiLevel3CountsAsUnreadable`,
      `#carNavigationOnThePhonePicksTheDefaultVehicle`,
      `#bicycleAndFootNavigationChooseNoVehicle`, `#aSelectionWritesOneDiagnosticsLine`.
      *Spec*: `vehicle-profile` — "A car session selects the vehicle the car identifies", "Phone car
      navigation uses the default vehicle".

- [x] 3.2 Wire the port in `:auto`: add `androidx.car.app:app-projected`, the hardware `<uses-feature>`,
      the `@RequiresCarApi(3)` `CarInfo.fetchModel()` call, and call `VehicleSelection` on session
      create, applying the result on the main dispatcher; every host-facing call guarded
      (`DesignCrossVariant.md` §8a-c).
      *Verification*: `./gradlew :auto:compileDebugKotlin` and `./gradlew :auto:test`.
      *Spec*: `vehicle-profile` — "A car session selects the vehicle the car identifies".

- [x] 3.3 Add the read-only chosen-vehicle row to `auto/settings/PreferencesScreen.kt` (label and
      source), and `PreferencesScreenTest#theRootNamesTheChosenVehicleAndItsSource`.
      *Verification*: `./gradlew :auto:test --tests "*PreferencesScreenTest*"`.
      *Spec*: `vehicle-profile` — "The chosen vehicle is visible on both surfaces and on the diagnostics
      line".

- [x] 3.4 Assert inertness: a test that a search request built with a configured vehicle equals the
      request built with an empty list (`VehicleSelectionTest#aConfiguredVehicleLeavesASearchRequestUnchanged`),
      and a revert-check mutating the request builder to attach the vehicle — red, restore, green.
      *Verification*: case green on HEAD, red under the mutation, green after restore.
      *Spec*: `vehicle-profile` — "A stored vehicle profile changes no search or route".

- [ ] 3.5 On-device (car): open the car's preferences root and record the chosen-vehicle row text and the
      `vehicle: selected …` diagnostics line read from the diagnostics screen; record that the host
      returned no model on the stationary emulator, so the fallback path is what the device proves and the
      model-match path is unit-test evidence only (stated, not implied).
      *Verification*: both lines recorded verbatim.
      *Spec*: `vehicle-profile` — "The chosen vehicle is visible on both surfaces and on the diagnostics
      line".

## 4. Glossary, documents and strings

- [x] 4.1 Declare the new domain words (`vehicle`, `plug type`, `charging speed`) in
      `guidelines/Glossary.md` and pass `tools/check-glossary.sh`.
      *Verification*: `tools/check-glossary.sh` exits 0.

- [x] 4.2 Add the label strings on both surfaces (`app` and `auto` `strings.xml`), the topic title
      "Fahrzeug", the socket-type names taken from libosmscout's `EnumToString` spellings, and the source
      names (model match, this head unit, created, default).
      *Verification*: `./gradlew :app:assembleDebug` has no missing-string warnings; a UI test reads each
      label.

- [x] 4.3 Record the vehicle topic in `guidelines/UIPhone.md`, the phone settings surface section, and state
      the store-only boundary in `guidelines/DesignStack.md` §9.
      *Verification*: the routed section reads correctly and `tools/check-doc-routes.sh` stays green.

- [x] 4.4 Rename the deep-link result's place case from `Destination` to `LinkDestination` — the shared
      parser, the app's share receiver, the car's action and log seams and their three cases — because
      `tools/check-glossary.sh` refuses a row whose declared type sits in a `platform` package
      (`misplaced-term destination#entity`) and the rename is what turns that check green.
      *Verification*: `tools/check-glossary.sh` green; `./gradlew :auto:testDebugUnitTest` green
      (`DeepLinkDecisionTest`, `DeepLinkReadTest`, `DeepLinkLogMessageTest`).

## 5. Close-out verification

- [x] 5.1 Run the app unit tests the change can affect and the auto unit tests; name any exclusion.
      *Verification*: `./gradlew :app:testDebugUnitTest :core:test :auto:test` green, exit code 0.

- [ ] 5.2 Run the gate once for both flavors before marking the change complete.
      *Verification*: the gate's verdict recorded per `guidelines/BuildEvidence.md` §4a.

- [x] 5.3 `openspec validate vehicle-energy-profile --strict` and
      `tools/check-change-readiness.sh openspec/changes/vehicle-energy-profile` both green after the last
      edit.
      *Verification*: both commands exit 0 with `LOOP-CHANGE-READY: ok`.

## Completion evidence (this run)

The XMLs named here stand in `evidence/` beside this file. Every tally was taken by this run on the branch
this change archives from, one focused invocation per module.

- 1.1, 1.2, 3.1, 3.4: `./gradlew :core:testDebugUnitTest --tests "com.naviveylin.core.vehicle.*"` —
  `TEST-com.naviveylin.core.vehicle.VehicleProfileTest.xml` (tests=10 failures=0 errors=0,
  2027-01-02T01:32:54Z) and `TEST-com.naviveylin.core.vehicle.VehicleSelectionTest.xml` (tests=9
  failures=0 errors=0, 2027-01-02T01:32:55Z).
- 1.4 revert-check: mutation of the default-repair rule against the same command, red recorded as
  `revert-check-1.4-red-VehicleProfileTest.xml` (tests=10 failures=1 errors=0, 2027-01-01T12:11:31Z) and
  green as the `VehicleProfileTest` tally above after restore.
- 2.3 revert-check: mutation of the DC chooser against the same command, red recorded as
  `revert-check-2.3-red-VehicleProfileTest.xml` (tests=10 failures=1 errors=0, 2027-01-01T12:13:26Z) and
  green as the `VehicleProfileTest` tally above after restore.
- 3.1 revert-check: mutation of the phone-navigation guard in
  `VehicleSelection.selectForPhoneNavigation` (the `profile != NavigationProfile.CAR` branch skipped), red
  recorded as `revert-check-bicycle-foot-red-VehicleSelectionTest.xml` (tests=9 failures=1 errors=0,
  2027-01-02T01:40:57Z, case `#bicycleAndFootNavigationChooseNoVehicle`: expected null, but was:v-vw)
  and green as the `VehicleSelectionTest` tally above after restore.
  * 3.4 carries no mutation: no production code attaches a vehicle to a search request, so there is no
  target to mutate. The inertness is asserted by
  `VehicleSelectionTest#aConfiguredVehicleLeavesASearchRequestUnchanged` in the green tally above, and a
  production seam written only for the mutation was refused by the package structure (a `feature` may not
  import another `feature`).
- 1.3, 2.1, 2.2, 4.2: `./gradlew :app:testMobileDebugUnitTest --tests "*SettingsRegistryTest" --tests
  "*SettingsSurfaceTest" --tests "*GermanTranslationCompletenessTest" --tests "*AppSettingsTest"` —
  `TEST-com.naviveylin.data.AppSettingsTest.xml` (tests=23 failures=0 errors=0, 2027-01-02T01:36:38Z),
  `TEST-com.naviveylin.ui.settings.SettingsRegistryTest.xml` (tests=6 failures=0 errors=0,
  2027-01-02T01:36:45Z), `TEST-com.naviveylin.ui.settings.SettingsSurfaceTest.xml` (tests=11 failures=0
  errors=0, 2027-01-02T01:36:45Z),
  `TEST-com.naviveylin.i18n.GermanTranslationCompletenessTest.xml` (tests=2 failures=0 errors=0,
  2027-01-02T01:36:39Z).
- 3.2, 3.3: `./gradlew :auto:testDebugUnitTest` —
  `TEST-com.naviveylin.auto.settings.PreferencesScreenTest.xml` (tests=7 failures=0 errors=0,
  2027-01-02T01:38:54Z), plus the three cases the vocabulary rename touches
  (`TEST-com.naviveylin.auto.host.DeepLinkDecisionTest.xml` tests=5, `…DeepLinkReadTest.xml` tests=4,
  `…DeepLinkLogMessageTest.xml` tests=4, all failures=0 errors=0, 2027-01-02T01:38:15Z–01:38:24Z).
- 1.1 structure row: `./gradlew :architecture:test` —
  `TEST-com.naviveylin.architecture.StructureReportTest.xml` (tests=3 failures=0 errors=0,
  2027-01-02T01:32:10Z).
- 4.1: `tools/check-glossary.sh` → `green rows=56 anchored=56 kinds=attribute,entity,operation,value
  files=413`.
- 4.3: `tools/check-doc-routes.sh` → `all 379 section references resolve, all 8 skill references resolve`.

Not taken, and why:

- 2.4 and 3.5 are on-device tasks. This run had no phone AVD and no car host attached, so the dump, the
  screenshot and the pixel-check verdict they ask for do not exist. They stay unchecked rather than claimed.
- 5.2 is the gate itself. It runs after this change is archived (the tree the gate measures is the one a
  round reads), so its line is the run's record, not a box this file can tick.
