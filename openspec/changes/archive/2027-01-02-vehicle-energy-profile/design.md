# Design — vehicle-energy-profile

## Context

libosmscout already imports charging stations: `ChargingStationFeature` (submodule
`libosmscout/include/osmscout/feature/ChargingStationFeature.h`) gives every `amenity=charging_station`
node a list of sockets, each with a `SocketType` (8 values), a `capacity` and an `output` string. The
app's POI search already offers `PoiCategories.FUEL` and `PoiCategories.CHARGING_STATION` but returns
names only — no socket values travel over the JNI bridge today.

On the app side the settings live in one JSON document, `AppSettings`, written through
`SettingsStorage.update` (serialized read-modify-write, lenient decode) and published by
`SettingsController`. The phone settings surface is driven by the `SettingsTopic` enum and the
`SettingsRegistry` tables; the car reads a subset, `AutoSettings`. Android Auto's Car App Library (1.7.0)
exposes `CarInfo.fetchModel()` from car app API level 3, returning `Model{manufacturer, name, year}`; the
host's `HostInfo` names the host app, not the car.

Two upstream defects in `ChargingStationFeature.cpp` mean CCS2 and Tesla Destination stations never match
(`Type2Combo` reads `socket:type1_combo` tags; `TeslaDestination` reads `socket:tesla_detination`). They
are filed as issues of their own and are out of this change's scope.

## Decisions

### D1 — Store the vehicle list in `AppSettings`

Alternatives: (a) a separate `vehicles.json` file, (b) `SharedPreferences`, (c) fields in `AppSettings`.

Chosen (c): one settings document, one write lock, one publication path (`SettingsController`), and both
surfaces already read a projection of it. A second file would need its own lock and its own
cross-surface publication for no gain; `SharedPreferences` is used nowhere else for user settings.
Risk: the settings document grows — bounded by a small list of profiles, and the lenient decode keeps an
older or newer file readable.

### D2 — The profile types and the selection rules live in `core`

Alternatives: (a) types in `:app`, mirrored into `AutoSettings` as strings, (b) in `core/vehicle`.

Chosen (b): the selection runs on the car side (`:auto`), so the rules and the profile types must be
visible to `:auto`; `:core` already declares the kotlinx-serialization plugin, so a `@Serializable`
profile needs no mirror and cannot drift. Risk: a new `core` package needs its row in
`architecture/structure.tsv` (task 1.1) and must satisfy `Structure.md` §2's import rule.

### D3 — Two plug slots (AC and DC) with one minimum power each

Alternatives: (a) one free set of the 8 socket types, (b) a single plug type with one minimum, (c) an AC
slot and a DC slot, each with its own minimum charging power.

Chosen (c): an EV almost always has two inlets (an AC one and a DC one), and its AC and DC maxima differ
by an order of magnitude, so one number would exclude all AC charging when set for DC. The partition
matches the database: 4 AC socket types (Type 1, Type 2, Type 2 Cable, Tesla Destination) and 4 DC ones
(Type 1 Combo, Type 2 Combo, Chademo, Tesla Supercharger), each socket type carrying its own `output`.
Risk: a car with two AC inlets cannot be expressed — not a case worth a free-set UI.

### D4 — An energy kind gates the slots; no fuel kind

Alternatives: (a) store a fuel kind (diesel, petrol, E10, LPG, CNG) beside the plugs, (b) no energy kind
at all, only the charging fields, (c) an energy kind (`UNSET`, `COMBUSTION`, `ELECTRIC`,
`PLUG_IN_HYBRID`) that gates the plug slots.

Chosen (c): the epic also covers a fuel car later, and an auto-created profile needs `UNSET` so it is not
labelled combustion before the user says so. The fuel kind is omitted because libosmscout's `amenity_fuel`
type carries only Name, NameAlt, Operator, Brand, OpeningHours, Phone and Website — a stored fuel kind
could not be matched against anything, and a value that cannot be evaluated is dead config. It returns
with a libosmscout fuel feature.

### D5 — One `defaultVehicleId` in the document

Alternatives: (a) a boolean `isDefault` per profile, (b) a `defaultVehicleId` field.

Chosen (b): "exactly one default" is then one field with one repair rule — removing the default promotes
the first remaining profile — instead of a scan that can find zero or two. Risk: a dangling id after a
hand-edited file; the loader repairs it with the same rule.

### D6 — Selection at car session start: model match, then a per-surface fallback

Alternatives: (a) manual only, (b) always auto-create a profile per session, (c) model identity match
first, then AAOS device binding, then the phone's one-time profile, then the default.

Chosen (c): the car's `Model` (manufacturer, name, year) is the only car identity the Car App Library
gives a projected app, and `HostInfo` is the host app (identical for every car), so the triple is the
match key; matching nothing creates a profile from the model and selects it, which keeps a first session
zero-typed. A host below car API level 3 answers no model and takes the fallback. On AAOS the app runs on
the head unit, so `Settings.Secure.ANDROID_ID` is the binding. On projection there is no car identity, so
one phone-wide flag creates a single profile once and later sessions fall back to the default. Risk: two
cars of the same model and year are indistinguishable (accepted limit of the API); `Model` may be null or
empty and must be treated as unreadable. VIN is not available (privileged `Car.PERMISSION_IDENTIFICATION`).

### D7 — Projection selects for the session; AAOS persists the binding

Alternatives: (a) persist the active vehicle on every selection, (b) session-only on projection, persisted
on AAOS.

Chosen (b): connecting to a rental car must not rewrite the phone's default vehicle; the AAOS head unit is
its own install and owns its vehicle. The active session vehicle is held beside the default so the phone's
Vehicle topic can mark both.

### D8 — The car's model is read through a port

Alternatives: (a) call `CarContext.carService(CarHardwareManager::class.java)` inline in the screen,
(b) a `CarModelSource` port in `core/vehicle` implemented in `:auto`.

Chosen (b): selection is then a pure unit-tested function over an injected model, and the car host path
keeps its rule that nothing blocking runs on the host thread and every host-facing call is guarded.

### D9 — Visibility on three places, one of them the diagnostics log

Alternatives: (a) diagnostics line only, (b) phone topic only, (c) car preferences root row, phone topic
marks and one diagnostics line.

Chosen (c): the owner asked how the chosen car is checked under the phone and under Android Auto; the
diagnostics screen is the one surface that reads the log on-device, so the line is readable without adb.
The car row is read-only — editing a plug while driving is not a driver-safe interaction. The line is
coordinate-free by `Logging.md`.

### D10 — No evaluation in this change

Alternatives: (a) filter POI search now, (b) store only and assert inertness.

Chosen (b): the JNI bridge exposes no socket values yet and the two upstream tag defects would make any
filter wrong for CCS2 and Tesla Destination; the epic's later point owns the bridge and the filter. A
unit test asserts a search request built with a configured vehicle equals one built with none.

## Threading model and lifecycle

- Settings reads and writes stay where they are: `SettingsStorage` on `Dispatchers.IO`, serialized by its
  mutex, published through `SettingsController.settings` (`StateFlow`).
- `CarInfo.fetchModel()` is asynchronous on the caller's `Executor`; it is called from the car session's
  screen scope on its own executor and its result is applied on the main dispatcher. No host-thread
  blocking work and no unguarded host-facing send (`DesignCrossVariant.md` §8a-c).
- The chosen-vehicle state is a `StateFlow` in the selection component; it is recomputed when the
  settings document changes and when a car session is created or destroyed, and cleared to the default
  when the session ends.
- No native call, no new thread pool, no new dispatcher.

## Verification

- Unit tests (JVM): `VehicleProfileTest` (slots, default invariant, settings round-trip and lenient load),
  `VehicleSelectionTest` (model match, create, AAOS binding, projection one-time, below-API-3 fallback,
  phone car navigation default, bicycle/foot none, diagnostics line, inert request),
  `SettingsSurfaceTest#theRootShowsFiveTopicsAndNoSettingRow` and
  `SettingsRegistryTest#theRootHoldsFiveTopicsInOrder`, `PreferencesScreenTest#theRootNamesTheChosenVehicleAndItsSource`.
- Revert-checks: the default invariant, the slot-class partition and the "no vehicle on bicycle/foot" rule
  each got one named mutation that turned its case red and was restored green (`evidence/`). The inertness
  assertion carries no mutation: no production code attaches a vehicle to a search request, so there is
  nothing to mutate, and a seam written only for the mutation is refused by the package structure.
- On-device: phone AVD — create a vehicle, set the default, read the UI-dump geometry of the vehicle topic
  and the default mark, take a screenshot of the topic; car — the preferences root row's text and the
  diagnostics line read from the diagnostics screen. A stationary emulator has no car `Model` the host
  returns, so the model-match path is proven by unit test with a fake `CarModelSource` and the device step
  is recorded as the fallback path only (stated, not implied).

## Open decisions

none
