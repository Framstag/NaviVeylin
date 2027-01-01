package com.naviveylin.ui.settings.specs

import com.naviveylin.R
import com.naviveylin.core.vehicle.AcPlugType
import com.naviveylin.core.vehicle.DcPlugType
import com.naviveylin.core.vehicle.EnergyKind
import com.naviveylin.core.vehicle.VehicleProfile
import com.naviveylin.settings.AppSettings
import com.naviveylin.ui.settings.SettingChoice
import com.naviveylin.ui.settings.SettingControl
import com.naviveylin.ui.settings.SettingControlPayload
import com.naviveylin.ui.settings.SettingScope
import com.naviveylin.ui.settings.SettingSpec
import com.naviveylin.ui.settings.SettingsSection
import com.naviveylin.ui.settings.SettingsTopic

/** The one section of the "Fahrzeug" page. */
private val vehicleSection = SettingsSection(SettingsTopic.VEHICLE, R.string.settings_section_vehicle)

/**
 * The energy kinds a profile may carry, in the order the spec names them, keyed by the stored enum name
 * (spec: `vehicle-profile` — "A vehicle profile carries an energy kind and two plug slots").
 */
private val energyChoices = listOf(
    SettingChoice(key = EnergyKind.UNSET.name, labelRes = R.string.settings_vehicle_energy_unset),
    SettingChoice(key = EnergyKind.COMBUSTION.name, labelRes = R.string.settings_vehicle_energy_combustion),
    SettingChoice(key = EnergyKind.ELECTRIC.name, labelRes = R.string.settings_vehicle_energy_electric),
    SettingChoice(
        key = EnergyKind.PLUG_IN_HYBRID.name,
        labelRes = R.string.settings_vehicle_energy_plugin_hybrid
    )
)

/**
 * The AC slot's options: "no AC plug" first, then the four AC socket types and nothing else — the names
 * are libosmscout's `ChargingStationFeature` spellings for that class, so a later filter matches the same
 * word the database carries (spec: `vehicle-profile` — "The AC slot names only AC socket types").
 */
private val acChoices = listOf(
    SettingChoice(key = "", labelRes = R.string.settings_vehicle_no_ac_plug)
) + listOf(
    SettingChoice(key = AcPlugType.TYPE_1.name, labelRes = R.string.plug_ac_type_1),
    SettingChoice(key = AcPlugType.TYPE_2.name, labelRes = R.string.plug_ac_type_2),
    SettingChoice(key = AcPlugType.TYPE_2_CABLE.name, labelRes = R.string.plug_ac_type_2_cable),
    SettingChoice(key = AcPlugType.TESLA_DESTINATION.name, labelRes = R.string.plug_ac_tesla_destination)
)

/** The DC slot's options, the mirror of [acChoices] (spec: "The DC slot names only DC socket types"). */
private val dcChoices = listOf(
    SettingChoice(key = "", labelRes = R.string.settings_vehicle_no_dc_plug)
) + listOf(
    SettingChoice(key = DcPlugType.TYPE_1_COMBO.name, labelRes = R.string.plug_dc_type_1_combo),
    SettingChoice(key = DcPlugType.TYPE_2_COMBO.name, labelRes = R.string.plug_dc_type_2_combo),
    SettingChoice(key = DcPlugType.CHADEMO.name, labelRes = R.string.plug_dc_chademo),
    SettingChoice(key = DcPlugType.TESLA_SUPERCHARGER.name, labelRes = R.string.plug_dc_tesla_supercharger)
)

/**
 * The stored profiles as the list's options, each carrying the mark it has: the default vehicle's option
 * says so, and the vehicle the running car session chose says so (spec: `vehicle-profile` — "The vehicle
 * topic marks default and session vehicle"). The labels are the profiles' own, so a profile the car
 * created from its model shows the model it was created from.
 */
private fun vehicleChoices(settings: AppSettings): List<SettingChoice> {
    val store = settings.vehicleStore
    return store.vehicles.map { vehicle ->
        SettingChoice(
            key = vehicle.id,
            label = vehicle.label,
            markRes = when (vehicle.id) {
                store.sessionVehicleId -> R.string.settings_vehicle_mark_session
                store.defaultVehicleId -> R.string.settings_vehicle_mark_default
                else -> null
            }
        )
    }
}

/** The default vehicle, or null while the document holds none. */
private fun AppSettings.defaultVehicle(): VehicleProfile? = vehicleStore.defaultVehicle

/**
 * Edit the default vehicle — the one the topic's editor rows act on, because a row edits the document
 * rather than an item of a list (design D1). A document with no vehicle answers itself unchanged, and
 * every row that would edit one is disabled in that state.
 */
private fun AppSettings.editDefaultVehicle(transform: (VehicleProfile) -> VehicleProfile): AppSettings {
    val store = vehicleStore
    val vehicle = store.defaultVehicle ?: return this
    val edited = transform(vehicle)
    return copy(
        vehicleStore = store.copy(
            vehicles = store.vehicles.map { if (it.id == vehicle.id) edited else it }
        ).repaired()
    )
}

private fun AppSettings.hasVehicle(): Boolean = vehicleStore.vehicles.isNotEmpty()

/**
 * The rows of the "Fahrzeug" topic (spec: `vehicle-profile`; spec: `settings-taxonomy` — "The settings
 * root holds five topics and no deeper level").
 *
 * The topic is the profile list plus the editor of the chosen (default) vehicle: the list marks the
 * default and the running session, and the rows below it edit that vehicle's label, energy kind and two
 * plug slots with one minimum charging power each. Nothing here is read by a search or a route — the
 * change stores the profile and asserts that inertness (spec: `vehicle-profile` — "A stored vehicle
 * profile changes no search or route").
 */
internal val vehicleTopicRows: List<SettingSpec> = listOf(
    SettingSpec(
        key = "vehicle-list",
        topic = SettingsTopic.VEHICLE,
        section = vehicleSection,
        scope = SettingScope.PHONE,
        labelRes = R.string.settings_vehicle_list,
        helpShortRes = R.string.settings_vehicle_list_help,
        control = SettingControl.SELECT,
        payload = null,
        choicesOf = ::vehicleChoices,
        surfaceContentDescriptionRes = R.string.settings_scope_phone,
        read = { settings -> settings.vehicleStore.defaultVehicleId.orEmpty() },
        write = { settings, id ->
            settings.copy(vehicleStore = settings.vehicleStore.withDefault(id))
        }
    ),
    SettingSpec(
        key = "vehicle-label",
        topic = SettingsTopic.VEHICLE,
        section = vehicleSection,
        scope = SettingScope.PHONE,
        labelRes = R.string.settings_vehicle_label,
        helpShortRes = R.string.settings_vehicle_label_help,
        control = SettingControl.TEXT,
        surfaceContentDescriptionRes = R.string.settings_scope_phone,
        enabled = { it.hasVehicle() },
        read = { settings -> settings.defaultVehicle()?.label.orEmpty() },
        write = { settings, label ->
            settings.editDefaultVehicle { it.copy(label = label) }
        }
    ),
    SettingSpec(
        key = "vehicle-energy-kind",
        topic = SettingsTopic.VEHICLE,
        section = vehicleSection,
        scope = SettingScope.PHONE,
        labelRes = R.string.settings_vehicle_energy_kind,
        helpShortRes = R.string.settings_vehicle_energy_kind_help,
        control = SettingControl.CHOICE,
        payload = SettingControlPayload.Choice(energyChoices),
        surfaceContentDescriptionRes = R.string.settings_scope_phone,
        enabled = { it.hasVehicle() },
        read = { settings -> settings.defaultVehicle()?.energyKind?.name.orEmpty() },
        write = { settings, kind ->
            val chosen = EnergyKind.entries.firstOrNull { it.name == kind }
            if (chosen == null) settings else settings.editDefaultVehicle { it.copy(energyKind = chosen) }
        }
    ),
    SettingSpec(
        key = "vehicle-ac-plug",
        topic = SettingsTopic.VEHICLE,
        section = vehicleSection,
        scope = SettingScope.PHONE,
        labelRes = R.string.settings_vehicle_ac_plug,
        helpShortRes = R.string.settings_vehicle_ac_plug_help,
        control = SettingControl.SELECT,
        payload = SettingControlPayload.Select(acChoices),
        surfaceContentDescriptionRes = R.string.settings_scope_phone,
        // A combustion vehicle hides both slots; a hidden value is kept, not cleared (spec: `vehicle-profile`
        // — "A combustion vehicle hides the plug slots").
        enabled = { settings -> settings.defaultVehicle()?.plugSlotsEditable == true },
        read = { settings -> settings.defaultVehicle()?.acPlugType?.name.orEmpty() },
        write = { settings, key ->
            val chosen = AcPlugType.entries.firstOrNull { it.name == key }
            settings.editDefaultVehicle { it.copy(acPlugType = chosen) }
        }
    ),
    SettingSpec(
        key = "vehicle-ac-min-kw",
        topic = SettingsTopic.VEHICLE,
        section = vehicleSection,
        scope = SettingScope.PHONE,
        labelRes = R.string.settings_vehicle_ac_min_kw,
        control = SettingControl.SLIDER,
        payload = SettingControlPayload.Slider(min = 0, max = 50, step = 1, endpointFormatRes = R.string.settings_vehicle_kw),
        valueFormatRes = R.string.settings_vehicle_kw,
        surfaceContentDescriptionRes = R.string.settings_scope_phone,
        enabled = { settings ->
            val vehicle = settings.defaultVehicle()
            vehicle?.plugSlotsEditable == true && vehicle.acPlugType != null
        },
        read = { settings -> settings.defaultVehicle()?.acMinKw?.toString().orEmpty() },
        write = { settings, kw ->
            val value = kw.toIntOrNull() ?: 0
            settings.editDefaultVehicle { it.copy(acMinKw = value.coerceIn(0, 50)) }
        }
    ),
    SettingSpec(
        key = "vehicle-dc-plug",
        topic = SettingsTopic.VEHICLE,
        section = vehicleSection,
        scope = SettingScope.PHONE,
        labelRes = R.string.settings_vehicle_dc_plug,
        helpShortRes = R.string.settings_vehicle_dc_plug_help,
        control = SettingControl.SELECT,
        payload = SettingControlPayload.Select(dcChoices),
        surfaceContentDescriptionRes = R.string.settings_scope_phone,
        enabled = { settings -> settings.defaultVehicle()?.plugSlotsEditable == true },
        read = { settings -> settings.defaultVehicle()?.dcPlugType?.name.orEmpty() },
        write = { settings, key ->
            val chosen = DcPlugType.entries.firstOrNull { it.name == key }
            settings.editDefaultVehicle { it.copy(dcPlugType = chosen) }
        }
    ),
    SettingSpec(
        key = "vehicle-dc-min-kw",
        topic = SettingsTopic.VEHICLE,
        section = vehicleSection,
        scope = SettingScope.PHONE,
        labelRes = R.string.settings_vehicle_dc_min_kw,
        control = SettingControl.SLIDER,
        payload = SettingControlPayload.Slider(
            min = 0,
            max = 350,
            step = 10,
            endpointFormatRes = R.string.settings_vehicle_kw
        ),
        valueFormatRes = R.string.settings_vehicle_kw,
        surfaceContentDescriptionRes = R.string.settings_scope_phone,
        enabled = { settings ->
            val vehicle = settings.defaultVehicle()
            vehicle?.plugSlotsEditable == true && vehicle.dcPlugType != null
        },
        read = { settings -> settings.defaultVehicle()?.dcMinKw?.toString().orEmpty() },
        write = { settings, kw ->
            val value = kw.toIntOrNull() ?: 0
            settings.editDefaultVehicle { it.copy(dcMinKw = value.coerceIn(0, 350)) }
        }
    )
)
