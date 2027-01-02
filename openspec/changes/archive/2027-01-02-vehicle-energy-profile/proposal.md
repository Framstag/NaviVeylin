# Proposal — vehicle-energy-profile

- LOOP-ROUTE: guidelines/DesignStack.md §9

## Why

E-mobility needs a per-vehicle energy profile before NaviVeylin can find the next fitting charging or
fuel station: the driver wants to configure what plug their car needs and how fast it must charge, so a
later change can ask (through the Android AI integration) for the next station that fits and route there.

This change stores that profile and nothing else. No search, POI list or route reads it yet — it is the
first point of the e-mobility epic, and the evaluation belongs to the two later points.

Fuel kind (diesel, petrol, E10, LPG, CNG) is **not** configured: libosmscout's `amenity_fuel` type
(`stylesheets/map.ost`) carries only Name, NameAlt, Operator, Brand, OpeningHours, Phone and Website — no
fuel-type feature exists to match against. Charging does match the database: libosmscout's
`ChargingStationFeature` stores, per `amenity=charging_station` node, a list of sockets with a socket type
(8-value enum), a capacity and a raw output string, so the profile's plug types and minimum charging
powers map 1:1 onto it.

Two upstream tag-mapping defects in `ChargingStationFeature` block the later search point and are filed
as their own tracker issues (not fixed here): `Type2Combo` (CCS2) reads `socket:type1_combo` tags, and
`TeslaDestination` reads the misspelt `socket:tesla_detination`.

## What Changes

- **Vehicle list in the shared settings document.** `AppSettings` gains a list of vehicle profiles, the
  default vehicle id, per-device bindings and the auto-create flags. Each profile carries a label, an
  energy kind (`UNSET`, `COMBUSTION`, `ELECTRIC`, `PLUG_IN_HYBRID`), an optional AC plug type with a
  minimum charging power in kW, an optional DC plug type with a minimum charging power in kW, and an
  optional model identity captured from the car (manufacturer, name, year).
- **New fifth settings topic "Fahrzeug".** The phone preferences root gains the topic; the topic lists
  the vehicles, marks the default and the active session vehicle, and edits one profile (label, energy
  kind, AC slot from the four AC socket types, DC slot from the four DC socket types, one minimum kW per
  slot).
- **Automatic selection when a car session starts.** When the host reports a readable car model
  (`androidx.car.app.hardware.info.CarInfo`, Car App API level 3+), a matching model identity selects
  the profile, or a profile is created from that model. When the model is unreadable, an AAOS head unit
  uses its own device binding (once per head unit) and a projected session uses the phone's one-time
  profile. With no car session, phone car navigation uses the default vehicle; bicycle and foot
  navigation choose none.
- **Visibility.** The car's preferences root names the chosen vehicle and how it was chosen; the
  vehicle topic marks default and session vehicle; each selection writes one coordinate-free
  diagnostics line `vehicle: selected id=… source=… label=…`.
- **No evaluation.** Configuring a vehicle leaves every search request, POI list, route calculation and
  announcement identical to the same request with no vehicle configured.

Additive: no breaking change to the settings file (a file without the new fields loads as an empty
list), no native/JNI change, no libosmscout submodule patch in this change. Rollback is the revert of
the change; a settings file written by it keeps loading on the reverted build through the existing
lenient `ignoreUnknownKeys` decode.

## Impact

- `app/src/main/java/com/naviveylin/settings/SettingsStorage.kt` — fields on `AppSettings` (vehicle list,
  default id, bindings, auto-create flags)
- `core/src/main/java/com/naviveylin/core/vehicle/VehicleProfile.kt`, `VehicleSelection.kt` — new package
  (serializable profile model, socket-type enums with their AC/DC class, selection rules), plus its row
  in `architecture/structure.tsv`
- `app/src/main/java/com/naviveylin/ui/settings/SettingsTopic.kt`, `SettingsRegistry.kt`,
  `ui/settings/specs/VehicleTopic.kt` — the fifth topic and its editor surface
- `core/src/main/java/com/naviveylin/core/port/AutoSettings.kt`, `AutoSettingsProvider.kt` — the car's
  view of the vehicle list, the bound/selected vehicle and the model identity
- `auto/src/main/java/com/naviveylin/auto/settings/PreferencesScreen.kt` —
  `androidx.car.app:app-projected` added to `:auto`, `CarInfo.fetchModel()` call guarded by
  `@RequiresCarApi(3)`, read-only chosen-vehicle row
- `app/src/main/res/values*/strings.xml`, `auto/src/main/res/values*/strings.xml`, `guidelines/Glossary.md`
  — new labels and domain words (`vehicle`, `plug type`, `charging speed`)
- `guidelines/UIPhone.md` — the vehicle topic on the phone settings surface (section route: §15)

## Capabilities

### New Capabilities

- `vehicle-profile`: a vehicle's energy kind, AC and DC plug slots with minimum charging powers, one
  default vehicle, persistence round-trip, automatic selection at car session start, the fallbacks to the
  default vehicle, visibility on both surfaces and the diagnostics line, and the store-only boundary.

### Modified Capabilities

- `settings-taxonomy`: the settings root holds five topics, in order — the new "Fahrzeug" topic joins
  the four.

No `fix-*` change: this is an additive feature, not a defect fix.

surface: 1 capability delta created and 1 modified — 8 requirement bodies added, 15 scenarios added, 1 requirement modified; app/src/main/java/com/naviveylin/settings/SettingsStorage.kt, app/src/main/java/com/naviveylin/ui/settings/SettingsTopic.kt, app/src/main/java/com/naviveylin/ui/settings/SettingsRegistry.kt, app/src/main/java/com/naviveylin/ui/settings/specs/VehicleTopic.kt, core/src/main/java/com/naviveylin/core/vehicle/VehicleProfile.kt, core/src/main/java/com/naviveylin/core/vehicle/VehicleSelection.kt, core/src/main/java/com/naviveylin/core/port/AutoSettings.kt, auto/src/main/java/com/naviveylin/auto/settings/PreferencesScreen.kt, architecture/structure.tsv; `git diff --stat HEAD -- app auto core architecture openspec`
