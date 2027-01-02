# vehicle-profile Specification

## Purpose

Owns what a vehicle's energy needs are — its energy kind, its AC and DC plug slots with a minimum
charging power each, one default vehicle per settings document — and how a vehicle is chosen when a car
session or phone car navigation starts, so a later change can match a search against the stored need
without the stored need having to be re-entered per surface.

## Requirements

### Requirement: A vehicle profile carries an energy kind and two plug slots

A vehicle profile SHALL hold a label, an energy kind (`UNSET`, `COMBUSTION`, `ELECTRIC`, `PLUG_IN_HYBRID`),
an optional AC plug type with a minimum charging power in kW, and an optional DC plug type with a minimum
charging power in kW. A minimum of 0 SHALL mean no minimum. Both plug slots SHALL stay editable while the
energy kind is not `COMBUSTION`.

#### Scenario: An electric vehicle round-trips its plug slots

- **WHEN** a vehicle's energy kind is `ELECTRIC` and an AC plug type with a minimum power is saved
- **THEN** reloading the settings returns the same energy kind, the AC plug type and the same minimum
- **Case**: VehicleProfileTest#anElectricVehicleRoundTripsItsPlugSlots

#### Scenario: A combustion vehicle hides the plug slots

- **WHEN** a vehicle's energy kind is `COMBUSTION`
- **THEN** neither plug slot is offered for editing, and any stored plug value is kept but not shown
- **Case**: VehicleProfileTest#aCombustionVehicleHidesThePlugSlots

#### Scenario: An unset energy kind keeps the plug slots

- **WHEN** a vehicle's energy kind is `UNSET` (an automatically created profile before the user edits it)
- **THEN** both plug slots are offered for editing
- **Case**: VehicleProfileTest#anUnsetEnergyKindKeepsThePlugSlots

### Requirement: Each plug slot offers only its socket class's four types

The AC slot SHALL offer only Type 1, Type 2, Type 2 Cable and Tesla Destination; the DC slot SHALL offer
only Type 1 Combo, Type 2 Combo, Chademo and Tesla Supercharger — the eight socket types of libosmscout's
`ChargingStationFeature`, partitioned by their AC/DC class. No socket type SHALL be offered in the other
slot.

#### Scenario: The AC slot names only AC socket types

- **WHEN** the user opens the AC plug picker
- **THEN** it offers exactly Type 1, Type 2, Type 2 Cable and Tesla Destination, plus "no AC plug"
- **Case**: VehicleProfileTest#theAcSlotOffersOnlyAcSocketTypes

#### Scenario: The DC slot names only DC socket types

- **WHEN** the user opens the DC plug picker
- **THEN** it offers exactly Type 1 Combo, Type 2 Combo, Chademo and Tesla Supercharger, plus "no DC plug"
- **Case**: VehicleProfileTest#theDcSlotOffersOnlyDcSocketTypes

### Requirement: Exactly one vehicle is the default

The settings document SHALL name exactly one default vehicle while the vehicle list is not empty.
Selecting another default SHALL move the mark, and removing the default SHALL leave one default while any
vehicle remains.

#### Scenario: Selecting a default moves the mark

- **WHEN** two vehicles exist and the user marks the second as the default
- **THEN** the second carries the default mark and the first does not
- **Case**: VehicleProfileTest#selectingADefaultMovesTheMark

#### Scenario: Removing the default leaves another default

- **WHEN** the default vehicle is removed and another vehicle remains
- **THEN** the remaining list carries exactly one default
- **Case**: VehicleProfileTest#removingTheDefaultLeavesAnotherDefault

### Requirement: The vehicle list round-trips through the settings file

The vehicle list, the default vehicle id, the per-device bindings and the auto-create flags SHALL be
persisted in the shared settings document and survive a reload. A settings file carrying none of these
fields SHALL load as an empty list, and an unknown key SHALL not discard stored vehicles.

#### Scenario: The vehicle list survives a reload

- **WHEN** two vehicles, a default id and a device binding are saved and the settings are reloaded
- **THEN** the same two vehicles, the same default id and the same binding are returned
- **Case**: VehicleProfileTest#theVehicleListSurvivesAReload

#### Scenario: A file without vehicle fields loads empty

- **WHEN** a settings file written before this change is loaded
- **THEN** it loads without error and the vehicle list is empty
- **Case**: VehicleProfileTest#aFileWithoutVehicleFieldsLoadsEmpty

#### Scenario: An unknown key keeps the stored vehicles

- **WHEN** the settings file holds an unknown top-level key beside the stored vehicles
- **THEN** the vehicles load unchanged
- **Case**: VehicleProfileTest#anUnknownKeyKeepsTheStoredVehicles

### Requirement: A car session selects the vehicle the car identifies

When a car session starts and the host reports a readable car model, the profile whose stored model
identity (manufacturer, name, year) matches SHALL be selected for that session; if none matches, a profile
SHALL be created from that model and selected. When the model is unreadable, an AAOS head unit SHALL use
its own device binding, creating one profile once per head unit, and a projected session SHALL use the
phone's one-time profile, created once if absent.

#### Scenario: A readable model matching a profile selects it

- **WHEN** a car session starts, the host reports manufacturer, name and year, and a profile carries that
  same model identity
- **THEN** that profile is selected for the session and no new profile is created
- **Case**: VehicleSelectionTest#aReadableModelMatchingAProfileSelectsIt

#### Scenario: An unmatched model creates and selects a profile

- **WHEN** a car session starts, the host reports a readable model, and no profile carries that identity
- **THEN** a profile is created with that model identity as its label source and energy kind `UNSET`, and
  it is selected
- **Case**: VehicleSelectionTest#anUnmatchedModelCreatesAndSelectsAProfile

#### Scenario: An unreadable model on AAOS uses the device binding

- **WHEN** a car session starts on AAOS, the host reports no readable model, and the head unit has no
  binding
- **THEN** one profile is created and bound to this head unit, and a later session on this head unit
  selects it without creating another
- **Case**: VehicleSelectionTest#anUnreadableModelOnAaosUsesTheDeviceBinding

#### Scenario: An unreadable model on projection uses the one-time profile

- **WHEN** a projected car session starts without a readable model and the phone's one-time flag is unset
- **THEN** one profile is created and selected, the flag is set, and a later projected session with no
  readable model selects the default without creating another profile
- **Case**: VehicleSelectionTest#anUnreadableModelOnProjectionUsesTheOneTimeProfile

#### Scenario: A host below car API level 3 counts as unreadable

- **WHEN** the connected host negotiates a car app API level below 3
- **THEN** the model is treated as unreadable and the fallback for that surface applies
- **Case**: VehicleSelectionTest#aHostBelowApiLevel3CountsAsUnreadable

### Requirement: Phone car navigation uses the default vehicle

When no car session is active and navigation runs with the car profile, the chosen vehicle SHALL be the
default vehicle. When navigation runs with the bicycle or foot profile, no vehicle SHALL be chosen.

#### Scenario: Car navigation on the phone picks the default vehicle

- **WHEN** no car session is active and navigation starts with the car profile while a default vehicle
  exists
- **THEN** the chosen vehicle is the default vehicle
- **Case**: VehicleSelectionTest#carNavigationOnThePhonePicksTheDefaultVehicle

#### Scenario: Bicycle and foot navigation choose no vehicle

- **WHEN** navigation runs with the bicycle or the foot profile
- **THEN** no vehicle is chosen and none is created
- **Case**: VehicleSelectionTest#bicycleAndFootNavigationChooseNoVehicle

### Requirement: The chosen vehicle is visible on both surfaces and on the diagnostics line

The car's preferences root SHALL show a read-only row naming the chosen vehicle and its source (model
match, this head unit, created, default). The phone's vehicle topic SHALL mark the default and the active
session vehicle. Each selection SHALL write one coordinate-free diagnostics line naming the vehicle id,
the source and the label.

#### Scenario: The car preferences root names the chosen vehicle

- **WHEN** the user opens the car's preferences root while a vehicle is chosen
- **THEN** one read-only row names the vehicle label and the source it was chosen by
- **Case**: PreferencesScreenTest#theRootNamesTheChosenVehicleAndItsSource

#### Scenario: The vehicle topic marks default and session vehicle

- **WHEN** the user opens the vehicle topic while a car session has selected another vehicle than the
  default
- **THEN** the default vehicle carries the default mark and the session vehicle carries the session mark
- **Case**: SettingsSurfaceTest#theVehicleTopicMarksDefaultAndSessionVehicle

#### Scenario: A selection writes one diagnostics line

- **WHEN** any vehicle selection is made
- **THEN** exactly one diagnostics line `vehicle: selected id=… source=… label=…` is written, carrying no
  coordinate
- **Case**: VehicleSelectionTest#aSelectionWritesOneDiagnosticsLine

### Requirement: A stored vehicle profile changes no search or route

The vehicle profile SHALL NOT filter, rank or alter any search request, POI list, route calculation or
announcement in this change: a request made with a configured vehicle SHALL be identical to the same
request made with no vehicle configured.

#### Scenario: A configured vehicle leaves a search request unchanged

- **WHEN** a search request is built while a vehicle with an AC and a DC plug and minimum powers is
  configured
- **THEN** the request carries no vehicle field and equals the request built with an empty vehicle list
- **Case**: VehicleSelectionTest#aConfiguredVehicleLeavesASearchRequestUnchanged
