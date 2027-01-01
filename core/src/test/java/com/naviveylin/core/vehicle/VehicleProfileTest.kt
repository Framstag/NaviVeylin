package com.naviveylin.core.vehicle

import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The model, the default invariant and the settings-file round-trip of the vehicle store (spec:
 * `vehicle-profile` — requirements 1 to 4).
 */
class VehicleProfileTest {

    private val json = Json { ignoreUnknownKeys = true }

    /** The shape of the shared settings document as far as the vehicle fields go. */
    @Serializable
    private data class SettingsFile(
        val followMode: Boolean = true,
        val vehicleStore: VehicleStore = VehicleStore()
    )

    private val electric = VehicleProfile(
        id = "v1",
        label = "Familienauto",
        energyKind = EnergyKind.ELECTRIC,
        acPlugType = AcPlugType.TYPE_2,
        acMinKw = 11,
        dcPlugType = DcPlugType.TYPE_2_COMBO,
        dcMinKw = 50
    )

    @Test
    fun anElectricVehicleRoundTripsItsPlugSlots() {
        val reloaded = json.decodeFromString(
            SettingsFile.serializer(),
            json.encodeToString(SettingsFile.serializer(), SettingsFile(vehicleStore = VehicleStore(listOf(electric))))
        )
        val vehicle = reloaded.vehicleStore.vehicles.single()
        assertEquals(EnergyKind.ELECTRIC, vehicle.energyKind)
        assertEquals(AcPlugType.TYPE_2, vehicle.acPlugType)
        assertEquals(11, vehicle.acMinKw)
        assertEquals(DcPlugType.TYPE_2_COMBO, vehicle.dcPlugType)
        assertEquals(50, vehicle.dcMinKw)
        assertEquals(electric, vehicle)
    }

    @Test
    fun aCombustionVehicleHidesThePlugSlots() {
        val combustion = electric.copy(energyKind = EnergyKind.COMBUSTION)
        assertFalse(combustion.plugSlotsEditable)
        // The stored value is kept, not cleared: switching back to electric keeps what the user entered.
        assertEquals(AcPlugType.TYPE_2, combustion.acPlugType)
        assertEquals(DcPlugType.TYPE_2_COMBO, combustion.dcPlugType)
    }

    @Test
    fun anUnsetEnergyKindKeepsThePlugSlots() {
        assertTrue(electric.copy(energyKind = EnergyKind.UNSET).plugSlotsEditable)
        assertTrue(electric.copy(energyKind = EnergyKind.PLUG_IN_HYBRID).plugSlotsEditable)
    }

    @Test
    fun theAcSlotOffersOnlyAcSocketTypes() {
        assertEquals(
            listOf(AcPlugType.TYPE_1, AcPlugType.TYPE_2, AcPlugType.TYPE_2_CABLE, AcPlugType.TESLA_DESTINATION),
            VehicleProfile.AC_PLUG_CHOICES
        )
        // The DC combos, the Chademo inlet and the supercharger are DC-only: the AC chooser names none.
        assertEquals(4, VehicleProfile.AC_PLUG_CHOICES.size)
        assertTrue(VehicleProfile.AC_PLUG_CHOICES.none { it.name.contains("COMBO") || it.name == "CHADEMO" })
    }

    @Test
    fun theDcSlotOffersOnlyDcSocketTypes() {
        assertEquals(
            listOf(DcPlugType.TYPE_1_COMBO, DcPlugType.TYPE_2_COMBO, DcPlugType.CHADEMO, DcPlugType.TESLA_SUPERCHARGER),
            VehicleProfile.DC_PLUG_CHOICES
        )
        assertEquals(4, VehicleProfile.DC_PLUG_CHOICES.size)
        assertTrue(VehicleProfile.DC_PLUG_CHOICES.none { it.name == "TYPE_2_CABLE" })
        assertTrue(VehicleProfile.DC_PLUG_CHOICES.none { it.name == "TYPE_1" || it.name == "TYPE_2" })
    }

    @Test
    fun selectingADefaultMovesTheMark() {
        val two = VehicleStore(listOf(electric, electric.copy(id = "v2", label = "Zweitwagen")))
            .withDefault("v1")
        val moved = two.withDefault("v2")
        assertEquals("v2", moved.defaultVehicleId)
        assertEquals(1, moved.vehicles.count { it.id == moved.defaultVehicleId })
    }

    @Test
    fun removingTheDefaultLeavesAnotherDefault() {
        val store = VehicleStore(listOf(electric, electric.copy(id = "v2"))).withDefault("v1")
        val remaining = store.withoutVehicle("v1")
        assertEquals(1, remaining.vehicles.size)
        assertEquals("v2", remaining.defaultVehicleId)
        assertEquals(remaining.defaultVehicleId, remaining.repaired().defaultVehicleId)
    }

    @Test
    fun theVehicleListSurvivesAReload() {
        val store = VehicleStore(listOf(electric, electric.copy(id = "v2")))
            .withDefault("v2")
            .withDeviceBinding("head-unit-1", "v2")
        val reloaded = json.decodeFromString(
            SettingsFile.serializer(),
            json.encodeToString(SettingsFile.serializer(), SettingsFile(vehicleStore = store))
        ).vehicleStore
        assertEquals(listOf(electric, electric.copy(id = "v2")), reloaded.vehicles)
        assertEquals("v2", reloaded.defaultVehicleId)
        assertEquals(mapOf("head-unit-1" to "v2"), reloaded.deviceBindings)
        assertEquals(store, reloaded)
    }

    @Test
    fun aFileWithoutVehicleFieldsLoadsEmpty() {
        val reloaded = json.decodeFromString(SettingsFile.serializer(), """{"followMode":false}""")
        assertTrue(reloaded.vehicleStore.vehicles.isEmpty())
        assertNull(reloaded.vehicleStore.defaultVehicleId)
        assertFalse(reloaded.followMode)
    }

    @Test
    fun anUnknownKeyKeepsTheStoredVehicles() {
        val text = json.encodeToString(SettingsFile.serializer(), SettingsFile(vehicleStore = VehicleStore(listOf(electric))))
            .removeSuffix("}") + ""","unknownKey":3}"""
        val reloaded = json.decodeFromString(SettingsFile.serializer(), text)
        assertEquals(listOf(electric), reloaded.vehicleStore.vehicles)
    }
}
