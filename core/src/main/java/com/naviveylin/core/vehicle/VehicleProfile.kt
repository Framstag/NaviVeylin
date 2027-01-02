package com.naviveylin.core.vehicle

import kotlinx.serialization.Serializable

/**
 * The AC socket types a car can charge from (spec: `vehicle-profile` — "Each plug slot offers only its
 * socket class's four types"). The names are libosmscout's `ChargingStationFeature` socket types for the
 * AC class, which is what a later change matches a charging station against; the stored value is the
 * enum name, so it never renames what a settings file holds.
 */
@Serializable
enum class AcPlugType {
    TYPE_1,
    TYPE_2,
    TYPE_2_CABLE,
    TESLA_DESTINATION
}

/** The DC socket types, the other half of libosmscout's eight (spec: `vehicle-profile` — same requirement). */
@Serializable
enum class DcPlugType {
    TYPE_1_COMBO,
    TYPE_2_COMBO,
    CHADEMO,
    TESLA_SUPERCHARGER
}

/**
 * What a vehicle is driven by. [UNSET] is an automatically created profile the user has not edited yet,
 * and it keeps both plug slots editable — only [COMBUSTION] hides them (spec: `vehicle-profile` — "A
 * vehicle profile carries an energy kind and two plug slots").
 */
@Serializable
enum class EnergyKind {
    UNSET,
    COMBUSTION,
    ELECTRIC,
    PLUG_IN_HYBRID
}

/**
 * The identity the car reports about itself, `CarInfo.Model` read whole (manufacturer, name, year). It is
 * the match key of a car session to a stored profile, because the host app's `HostInfo` is identical for
 * every car (design D6).
 */
@Serializable
data class CarModelIdentity(
    val manufacturer: String = "",
    val name: String = "",
    val year: String = ""
) {
    /** A model is readable only when the host named it; an empty triple is no model (design D6). */
    val isReadable: Boolean get() = manufacturer.isNotBlank() || name.isNotBlank()

    /** The label an automatically created profile carries, so a first session is zero-typed. */
    val label: String
        get() = listOf(manufacturer, name, year).filter { it.isNotBlank() }.joinToString(" ")
}

/**
 * One vehicle's energy needs: a label, an energy kind, and one AC and one DC plug slot with the minimum
 * charging power each slot requires (spec: `vehicle-profile` — "A vehicle profile carries an energy kind
 * and two plug slots"). A minimum of 0 means no minimum, and a `null` plug type means the vehicle has no
 * inlet of that class.
 */
@Serializable
data class VehicleProfile(
    val id: String,
    val label: String,
    val energyKind: EnergyKind = EnergyKind.UNSET,
    val acPlugType: AcPlugType? = null,
    val acMinKw: Int = 0,
    val dcPlugType: DcPlugType? = null,
    val dcMinKw: Int = 0,
    /** The identity this profile was matched to, null for a profile the user typed or a fallback one. */
    val modelIdentity: CarModelIdentity? = null
) {
    /**
     * Whether the plug slots are offered for editing: a combustion vehicle hides them, every other kind
     * (including [EnergyKind.UNSET]) shows them (spec: `vehicle-profile` — "A combustion vehicle hides the
     * plug slots", "An unset energy kind keeps the plug slots"). A hidden value is kept, not cleared.
     */
    val plugSlotsEditable: Boolean get() = energyKind != EnergyKind.COMBUSTION

    /**
     * The AC plug types this vehicle may be configured with, in the order the picker shows them. A
     * `null` entry precedes them as "no AC plug" — the slot is optional, the class is not: no DC type is
     * ever offered here (spec: `vehicle-profile` — "The AC slot names only AC socket types").
     */
    companion object {
        val AC_PLUG_CHOICES: List<AcPlugType> = AcPlugType.entries.toList()

        /** The DC chooser's set, the mirror of [AC_PLUG_CHOICES] (spec: "The DC slot names only DC socket types"). */
        val DC_PLUG_CHOICES: List<DcPlugType> = DcPlugType.entries.toList()
    }
}

/**
 * The one-time flags an automatic profile creation sets, so a later session never creates a second
 * profile for the same surface (spec: `vehicle-profile` — "An unreadable model on projection uses the
 * one-time profile").
 */
@Serializable
data class AutoCreateFlags(
    /** The phone's one-time profile for projected sessions exists. */
    val projectionProfileCreated: Boolean = false,
    /** A profile bound to this head unit exists (the binding itself is in [VehicleStore.deviceBindings]). */
    val aaosProfileCreated: Boolean = false
)

/**
 * The vehicle side of the shared settings document: the profiles, the one default, the per-device
 * bindings of an AAOS head unit and the auto-create flags (spec: `vehicle-profile` — "The vehicle list
 * round-trips through the settings file"). Every reader first meets [repaired], so the invariant of
 * "Exactly one vehicle is the default" holds for a hand-edited or older file too.
 */
@Serializable
data class VehicleStore(
    val vehicles: List<VehicleProfile> = emptyList(),
    val defaultVehicleId: String? = null,
    /** `ANDROID_ID` of an AAOS head unit to the id of the profile bound to it. */
    val deviceBindings: Map<String, String> = emptyMap(),
    val autoCreateFlags: AutoCreateFlags = AutoCreateFlags(),
    /**
     * The vehicle the running car session selected, or null while no session is active. It sits beside
     * the default rather than replacing it (design D7), so the phone's vehicle topic can mark both (spec:
     * `vehicle-profile` — "The vehicle topic marks default and session vehicle").
     */
    val sessionVehicleId: String? = null
) {
    /** The default vehicle: the marked one, or the first one when the mark names nothing stored. */
    val defaultVehicle: VehicleProfile?
        get() = vehicles.firstOrNull { it.id == defaultVehicleId } ?: vehicles.firstOrNull()

    /**
     * The store with exactly one default while the list is not empty, and none while it is (spec:
     * `vehicle-profile` — "Exactly one vehicle is the default"). Idempotent, so every mutation routes
     * through it and no caller has to restate the rule.
     */
    fun repaired(): VehicleStore {
        val marked = vehicles.firstOrNull { it.id == defaultVehicleId } ?: vehicles.firstOrNull()
        val repairedDefault =
            if (marked?.id == defaultVehicleId) this else copy(defaultVehicleId = marked?.id)
        val repairedSession = repairedDefault.sessionVehicleId
            ?.takeIf { id -> repairedDefault.vehicles.any { it.id == id } }
        return if (repairedSession == repairedDefault.sessionVehicleId) {
            repairedDefault
        } else {
            repairedDefault.copy(sessionVehicleId = repairedSession)
        }
    }

    /** The vehicle the running session chose, or null for a session that chose none. */
    val sessionVehicle: VehicleProfile?
        get() = vehicles.firstOrNull { it.id == sessionVehicleId }

    /** Record the vehicle a car session selected, or clear it with null (design D7). */
    fun withSessionVehicle(id: String?): VehicleStore =
        if (id == null || vehicles.any { it.id == id }) copy(sessionVehicleId = id) else this

    /** Mark [id] as the default; the mark moves, it never multiplies (spec: "Selecting a default moves the mark"). */
    fun withDefault(id: String): VehicleStore =
        if (vehicles.none { it.id == id }) this else copy(defaultVehicleId = id).repaired()

    /**
     * Drop [id] and its device bindings, repairing the default so a remaining vehicle carries it (spec:
     * "Removing the default leaves another default").
     */
    fun withoutVehicle(id: String): VehicleStore = copy(
        vehicles = vehicles.filterNot { it.id == id },
        deviceBindings = deviceBindings.filterValues { it != id }
    ).repaired()

    /** Add [profile]; it becomes the default when the store had none, and the mark otherwise stays put. */
    fun withVehicle(profile: VehicleProfile): VehicleStore {
        val added = copy(
            vehicles = vehicles.filterNot { it.id == profile.id } + profile,
            defaultVehicleId = defaultVehicleId ?: profile.id
        )
        return added.repaired()
    }

    /** Bind [deviceId] to [vehicleId], so a later session on that head unit selects it (design D6). */
    fun withDeviceBinding(deviceId: String, vehicleId: String): VehicleStore =
        copy(deviceBindings = deviceBindings + (deviceId to vehicleId))
}
