# Tasks — vehicle-energy-profile

## 1. Core model, storage and the structure row

- [ ] 1.1 Add the package `com.naviveylin.core.vehicle` — `VehicleProfile` (`@Serializable`: id, label,
      energy kind, AC plug type + min kW, DC plug type + min kW, optional model identity) and the two plug
      enums partitioned by AC/DC class — and its row in `architecture/structure.tsv`.
      *Verification*: `./gradlew :architecture:test` (or the architecture task) lists no unclassified
      package; the structure self-test still passes.
      *Spec*: `vehicle-profile` — "A vehicle profile carries an energy kind and two plug slots", "Each
      plug slot offers only its socket class's four types".

- [ ] 1.2 Add `VehicleProfileTest` covering the model and the settings round-trip: slot values, the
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

- [ ] 1.3 Add the vehicle fields to `AppSettings` (`SettingsStorage.kt`: vehicle list, default id,
      per-device bindings, auto-create flags), with the default-repair rule on load, and to the
      `AutoSettings` projection.
      *Verification*: `./gradlew :app:test --tests "com.naviveylin.data.AppSettingsTest"` stays green and a
      new case loads a file without the fields as an empty list.
      *Spec*: `vehicle-profile` — "The vehicle list round-trips through the settings file".

- [ ] 1.4 Revert-check the default invariant: mutate the repair rule so removing the default leaves no
      default, run `#removingTheDefaultLeavesAnotherDefault` forced red, restore, forced green.
      *Verification*: red and green runs recorded with their timestamps (`revert-check` skill).
      *Spec*: `vehicle-profile` — "Exactly one vehicle is the default".

## 2. Phone: the "Fahrzeug" topic

- [ ] 2.1 Add `SettingsTopic.VEHICLE` ("Fahrzeug") between Navigation & Route and Hints & Language, its
      table `ui/settings/specs/VehicleTopic.kt`, and the list + profile editor surface (label, energy
      kind, AC slot and min kW, DC slot and min kW, default mark, session mark).
      *Verification*: `./gradlew :app:test --tests "com.naviveylin.ui.settings.*"`.
      *Spec*: `settings-taxonomy` — "The settings root holds five topics and no deeper level";
      `vehicle-profile` — "The chosen vehicle is visible on both surfaces and on the diagnostics line".

- [ ] 2.2 Update the two root-order cases to five topics and five entries:
      `SettingsSurfaceTest#theRootShowsFiveTopicsAndNoSettingRow` and
      `SettingsRegistryTest#theRootHoldsFiveTopicsInOrder`, and add
      `SettingsSurfaceTest#theVehicleTopicMarksDefaultAndSessionVehicle` (the root enumerates five topics
      and the topic page holds rows, not categories).
      *Verification*: `./gradlew :app:test --tests "com.naviveylin.ui.settings.*"`.

- [ ] 2.3 Revert-check the slot partition: mutate the DC chooser to offer an AC type, run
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

- [ ] 3.1 Add the `CarModelSource` port and `VehicleSelection` in `core/vehicle`: model identity match,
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

- [ ] 3.2 Wire the port in `:auto`: add `androidx.car.app:app-projected`, the hardware `<uses-feature>`,
      the `@RequiresCarApi(3)` `CarInfo.fetchModel()` call, and call `VehicleSelection` on session
      create, applying the result on the main dispatcher; every host-facing call guarded
      (`DesignCrossVariant.md` §8a-c).
      *Verification*: `./gradlew :auto:compileDebugKotlin` and `./gradlew :auto:test`.
      *Spec*: `vehicle-profile` — "A car session selects the vehicle the car identifies".

- [ ] 3.3 Add the read-only chosen-vehicle row to `auto/settings/PreferencesScreen.kt` (label and
      source), and `PreferencesScreenTest#theRootNamesTheChosenVehicleAndItsSource`.
      *Verification*: `./gradlew :auto:test --tests "*PreferencesScreenTest*"`.
      *Spec*: `vehicle-profile` — "The chosen vehicle is visible on both surfaces and on the diagnostics
      line".

- [ ] 3.4 Assert inertness: a test that a search request built with a configured vehicle equals the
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

- [ ] 4.1 Declare the new domain words (`vehicle`, `plug type`, `charging speed`) in
      `guidelines/Glossary.md` and pass `tools/check-glossary.sh`.
      *Verification*: `tools/check-glossary.sh` exits 0.

- [ ] 4.2 Add the label strings on both surfaces (`app` and `auto` `strings.xml`), the topic title
      "Fahrzeug", the socket-type names taken from libosmscout's `EnumToString` spellings, and the source
      names (model match, this head unit, created, default).
      *Verification*: `./gradlew :app:assembleDebug` has no missing-string warnings; a UI test reads each
      label.

- [ ] 4.3 Record the vehicle topic in `guidelines/UIPhone.md` §15 (phone surfaces — settings) and state
      the store-only boundary in `guidelines/DesignStack.md` §9.
      *Verification*: the routed section reads correctly and `tools/check-doc-routes.sh` stays green.

## 5. Close-out verification

- [ ] 5.1 Run the app unit tests the change can affect and the auto unit tests; name any exclusion.
      *Verification*: `./gradlew :app:testDebugUnitTest :core:test :auto:test` green, exit code 0.

- [ ] 5.2 Run the gate once for both flavors before marking the change complete.
      *Verification*: the gate's verdict recorded per `guidelines/BuildEvidence.md` §4a.

- [ ] 5.3 `openspec validate vehicle-energy-profile --strict` and
      `tools/check-change-readiness.sh openspec/changes/vehicle-energy-profile` both green after the last
      edit.
      *Verification*: both commands exit 0 with `LOOP-CHANGE-READY: ok`.
