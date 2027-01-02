package com.naviveylin.core.vehicle

import com.naviveylin.core.search.SearchQueryParser
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The selection rules at car session start and on the phone (spec: `vehicle-profile` — "A car session
 * selects the vehicle the car identifies", "Phone car navigation uses the default vehicle") and the
 * inertness of the stored profile (spec: "A stored vehicle profile changes no search or route").
 */
class VehicleSelectionTest {

    private val lines = mutableListOf<String>()

    private fun selection(carApiLevel: Int = VehicleSelection.MIN_MODEL_API_LEVEL) = VehicleSelection(
        ids = VehicleIdSource { "new-${lines.size}" },
        log = SelectionLog { lines += it },
        carApiLevel = carApiLevel
    )

    private val model = CarModelIdentity(manufacturer = "VW", name = "ID.4", year = "2023")

    private val matched = VehicleProfile(
        id = "v-vw",
        label = "VW ID.4 2023",
        energyKind = EnergyKind.ELECTRIC,
        modelIdentity = model
    )

    private val other = VehicleProfile(id = "v-other", label = "Zweitwagen")

    @Test
    fun aReadableModelMatchingAProfileSelectsIt() {
        val store = VehicleStore(listOf(matched, other)).withDefault("v-other")
        val result = selection().selectForCarSession(store, CarSurface.PROJECTION, model = model)
        assertEquals(SelectionSource.MODEL_MATCH, result.source)
        assertEquals("v-vw", result.vehicleId)
        assertEquals(2, result.store.vehicles.size)
        assertEquals(1, lines.size)
    }

    @Test
    fun anUnmatchedModelCreatesAndSelectsAProfile() {
        val store = VehicleStore(listOf(other)).withDefault("v-other")
        val result = selection().selectForCarSession(store, CarSurface.AAOS, deviceId = "head-1", model = model)
        assertEquals(SelectionSource.CREATED, result.source)
        val created = result.vehicle!!
        assertEquals("VW ID.4 2023", created.label)
        assertEquals(model, created.modelIdentity)
        assertEquals(EnergyKind.UNSET, created.energyKind)
        assertEquals(created.id, result.store.defaultVehicleId)
    }

    @Test
    fun anUnreadableModelOnAaosUsesTheDeviceBinding() {
        val first = selection().selectForCarSession(VehicleStore(), CarSurface.AAOS, deviceId = "head-1")
        assertEquals(SelectionSource.CREATED, first.source)
        val boundId = first.store.deviceBindings["head-1"]
        assertEquals(first.vehicleId, boundId)
        assertTrue(first.store.autoCreateFlags.aaosProfileCreated)

        val second = selection().selectForCarSession(first.store, CarSurface.AAOS, deviceId = "head-1")
        assertEquals(SelectionSource.THIS_HEAD_UNIT, second.source)
        assertEquals(first.vehicleId, second.vehicleId)
        assertEquals(1, second.store.vehicles.size)
    }

    @Test
    fun anUnreadableModelOnProjectionUsesTheOneTimeProfile() {
        val first = selection().selectForCarSession(VehicleStore(), CarSurface.PROJECTION)
        assertEquals(SelectionSource.CREATED, first.source)
        assertTrue(first.store.autoCreateFlags.projectionProfileCreated)

        val second = selection().selectForCarSession(first.store, CarSurface.PROJECTION)
        assertEquals(SelectionSource.DEFAULT, second.source)
        assertEquals(first.vehicleId, second.vehicleId)
        assertEquals(1, second.store.vehicles.size)
    }

    @Test
    fun aHostBelowApiLevel3CountsAsUnreadable() {
        val store = VehicleStore(listOf(matched)).withDefault(matched.id)
        val result = selection(carApiLevel = 2).selectForCarSession(store, CarSurface.AAOS, deviceId = "head-2", model = model)
        // The model is not read at all: the head-unit fallback creates and binds instead of matching v-vw.
        assertEquals(SelectionSource.CREATED, result.source)
        assertNotEquals("v-vw", result.vehicleId)
        assertEquals(result.vehicleId, result.store.deviceBindings["head-2"])
    }

    @Test
    fun carNavigationOnThePhonePicksTheDefaultVehicle() {
        val store = VehicleStore(listOf(matched, other)).withDefault("v-other")
        val result = selection().selectForPhoneNavigation(store, NavigationProfile.CAR)
        assertEquals(SelectionSource.DEFAULT, result.source)
        assertEquals("v-other", result.vehicleId)
        assertEquals(store, result.store)
    }

    @Test
    fun bicycleAndFootNavigationChooseNoVehicle() {
        val store = VehicleStore(listOf(matched)).withDefault(matched.id)
        for (profile in listOf(NavigationProfile.BICYCLE, NavigationProfile.FOOT)) {
            val result = selection().selectForPhoneNavigation(store, profile)
            assertNull(result.vehicleId)
            assertEquals(SelectionSource.NONE, result.source)
            assertEquals(store, result.store)
        }
    }

    @Test
    fun aSelectionWritesOneDiagnosticsLine() {
        val store = VehicleStore(listOf(matched, other)).withDefault("v-other")
        selection().selectForCarSession(store, CarSurface.PROJECTION, model = model)
        // Exactly one line, naming the selected id, the source and the profile's own label — and no
        // coordinate: the line is the three fields and nothing else.
        assertEquals(
            listOf("vehicle: selected id=v-vw source=model-match label=VW ID.4 2023"),
            lines
        )
    }

    @Test
    fun aConfiguredVehicleLeavesASearchRequestUnchanged() {
        // Nothing in this change builds, filters or ranks a search request: a selection writes the vehicle
        // store and nothing else, so the request the same query yields is identical before and after a
        // selection with a vehicle configured (spec: `vehicle-profile` — "A stored vehicle profile changes
        // no search or route").
        val configured = VehicleStore(listOf(matched)).withDefault(matched.id)
        val before = SearchQueryParser.criteriaOf("Hauptstraße 5")
        val result = VehicleSelection().selectForPhoneNavigation(configured, NavigationProfile.CAR)
        val after = SearchQueryParser.criteriaOf("Hauptstraße 5")
        assertEquals(before, after)
        assertEquals("v-vw", result.vehicleId)
    }
}
