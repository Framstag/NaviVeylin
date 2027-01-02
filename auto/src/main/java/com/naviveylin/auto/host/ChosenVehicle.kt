package com.naviveylin.auto.host

import com.naviveylin.core.vehicle.SelectionSource
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/**
 * The vehicle the running car session chose, as the car's preferences root names it (spec:
 * `vehicle-profile` — "The chosen vehicle is visible on both surfaces and on the diagnostics line";
 * design D9). Read-only on the car: editing a plug while driving is not a driver-safe interaction, so the
 * root names the choice and its [source] and nothing on the car changes it.
 */
data class ChosenVehicle(
    /** The profile's label, the name the driver sees in the phone's vehicle topic. */
    val label: String,
    /** How the session arrived at this profile — the word the row shows beside the label. */
    val source: SelectionSource
)

/**
 * The car surface's record of the live session's vehicle: one value per process, written by
 * [com.naviveylin.auto.navigation.NavigationSession] when it selects and cleared when the session ends
 * (design D7). In memory only — the persisted store carries the profiles, and a value left over from a
 * session that died with the process could not be told from a live one.
 */
object ChosenVehicleRecord {

    private val _chosen = MutableStateFlow<ChosenVehicle?>(null)

    /** The vehicle the live session chose, or null while no session has chosen one. */
    val chosen: StateFlow<ChosenVehicle?> = _chosen.asStateFlow()

    /** Record [chosen], or clear the record with null when the session ends. */
    fun publish(chosen: ChosenVehicle?) {
        _chosen.value = chosen
    }
}
