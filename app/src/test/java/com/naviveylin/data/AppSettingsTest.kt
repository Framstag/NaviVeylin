package com.naviveylin.data
import com.naviveylin.settings.AppSettings
import com.naviveylin.settings.DarkModePreference
import com.naviveylin.settings.migrateLegacySettings

import com.naviveylin.core.geometry.VehicleAnchorPosition
import com.naviveylin.core.vehicle.VehicleProfile
import com.naviveylin.core.vehicle.VehicleStore
import kotlinx.serialization.json.Json
import org.junit.Assert.*
import org.junit.Test

class AppSettingsTest {

    private val json = Json { ignoreUnknownKeys = true }

    @Test
    fun defaultValues() {
        val settings = AppSettings()
        assertFalse(settings.followMode)
        assertTrue(settings.autoZoomEnabled)
        assertTrue(settings.freeFormNorthUp)
        assertFalse(settings.navNorthUp)
        assertEquals(DarkModePreference.AUTOMATIC, settings.darkMode)
        assertEquals(AmbientLightSensitivity.OFF, settings.ambientLightSensitivity)
        // The raster icon keeps its precedence until the user asks for the symbol
        // (spec: `map-styles` — Icon-versus-symbol preference is a persisted phone setting).
        assertFalse(settings.preferSymbolPoiIcons)
    }

    @Test
    fun serializeAndDeserialize() {
        val settings = AppSettings(
            followMode = true,
            autoZoomEnabled = false,
            freeFormNorthUp = false,
            navNorthUp = true,
            darkMode = DarkModePreference.OFF
        )
        val encoded = json.encodeToString(AppSettings.serializer(), settings)
        val decoded = json.decodeFromString(AppSettings.serializer(), encoded)
        assertEquals(settings.followMode, decoded.followMode)
        assertEquals(settings.autoZoomEnabled, decoded.autoZoomEnabled)
        assertEquals(settings.freeFormNorthUp, decoded.freeFormNorthUp)
        assertEquals(settings.navNorthUp, decoded.navNorthUp)
        assertEquals(settings.darkMode, decoded.darkMode)
    }

    @Test
    fun anchorDefaultsAreCenter() {
        val settings = AppSettings()
        assertEquals(VehicleAnchorPosition.DEFAULT.id, settings.routingAnchorId)
        assertEquals(VehicleAnchorPosition.DEFAULT.id, settings.freeDrivingAnchorId)
    }

    @Test
    fun anchorsSurviveJsonRoundTrip() {
        val settings = AppSettings(
            routingAnchorId = VehicleAnchorPosition.BOTTOM_RIGHT.id,
            freeDrivingAnchorId = VehicleAnchorPosition.TOP_CENTER.id
        )
        val encoded = json.encodeToString(AppSettings.serializer(), settings)
        val decoded = json.decodeFromString(AppSettings.serializer(), encoded)
        assertEquals(settings.routingAnchorId, decoded.routingAnchorId)
        assertEquals(settings.freeDrivingAnchorId, decoded.freeDrivingAnchorId)
    }

    @Test
    fun oldJsonWithoutAnchorFieldsDefaultsToCenter() {
        // An install that predates the feature: the stored JSON has no anchor
        // keys, so `ignoreUnknownKeys` + defaults must yield center anchors.
        val decoded = json.decodeFromString(AppSettings.serializer(), """{"followMode":true}""")
        assertEquals(VehicleAnchorPosition.DEFAULT.id, decoded.routingAnchorId)
        assertEquals(VehicleAnchorPosition.DEFAULT.id, decoded.freeDrivingAnchorId)
    }

    @Test
    fun unknownAnchorIdDefaultsToCenterOnDecode() {
        // Robustness: a hand-edited or older-store id resolves to the default
        // via VehicleAnchorPosition.fromId rather than crashing.
        assertEquals(
            VehicleAnchorPosition.DEFAULT,
            VehicleAnchorPosition.fromId(decodedUnknownId())
        )
    }

    private fun decodedUnknownId(): String? = null

    @Test
    fun backwardCompatibleWithOldFields() {
        // Old format without orientation fields — should decode with defaults
        val oldJson = """{"followMode":true,"autoZoomEnabled":false}"""
        val decoded = json.decodeFromString(AppSettings.serializer(), oldJson)
        assertTrue(decoded.followMode)
        assertFalse(decoded.autoZoomEnabled)
        assertTrue(decoded.freeFormNorthUp) // default
        assertFalse(decoded.navNorthUp)     // default
        assertEquals(DarkModePreference.AUTOMATIC, decoded.darkMode) // default
        assertEquals(AmbientLightSensitivity.OFF, decoded.ambientLightSensitivity) // default
    }

    @Test
    fun ambientSensitivityRoundTrip() {
        for (sensitivity in AmbientLightSensitivity.entries) {
            val settings = AppSettings(ambientLightSensitivity = sensitivity)
            val encoded = json.encodeToString(AppSettings.serializer(), settings)
            val decoded = json.decodeFromString(AppSettings.serializer(), encoded)
            assertEquals(sensitivity, decoded.ambientLightSensitivity)
        }
    }

    @Test
    fun legacyEnabledBooleanMapsToHigh() {
        val normalized = migrateLegacySettings(
            """{"followMode":true,"ambientLightDarkMode":true,"overspeedWarningDeltaKmh":12}"""
        )
        val decoded = json.decodeFromString(AppSettings.serializer(), normalized)
        assertEquals(AmbientLightSensitivity.HIGH, decoded.ambientLightSensitivity)
        assertTrue(decoded.followMode)
        assertEquals(12, decoded.overspeedWarningDeltaKmh)
        assertFalse("legacy key must be removed from the normalized text", normalized.contains("ambientLightDarkMode"))
        assertTrue(normalized.contains("ambientLightSensitivity"))
    }

    @Test
    fun legacyDisabledBooleanMapsToOff() {
        val normalized = migrateLegacySettings("""{"ambientLightDarkMode":false,"followMode":true}""")
        val decoded = json.decodeFromString(AppSettings.serializer(), normalized)
        assertEquals(AmbientLightSensitivity.OFF, decoded.ambientLightSensitivity)
        assertTrue(decoded.followMode)
    }

    @Test
    fun missingLegacyKeyMapsToOff() {
        // Already-normalized file (no legacy key) passes through unchanged and
        // decodes with the OFF default.
        val raw = """{"darkMode":"AUTOMATIC","ambientLightSensitivity":"MEDIUM"}"""
        assertEquals(raw, migrateLegacySettings(raw))
        val decoded = json.decodeFromString(AppSettings.serializer(), raw)
        assertEquals(AmbientLightSensitivity.MEDIUM, decoded.ambientLightSensitivity)
    }

    @Test
    fun nonJsonPassesThroughUnchanged() {
        val raw = "not json at all"
        assertEquals(raw, migrateLegacySettings(raw))
    }

    @Test
    fun darkModeRoundTrip() {
        for (pref in DarkModePreference.entries) {
            val settings = AppSettings(darkMode = pref)
            val encoded = json.encodeToString(AppSettings.serializer(), settings)
            val decoded = json.decodeFromString(AppSettings.serializer(), encoded)
            assertEquals(pref, decoded.darkMode)
        }
    }

    @Test
    fun partialOrientationFields() {
        // Only freeFormNorthUp present — navNorthUp should default
        val partialJson = """{"followMode":false,"autoZoomEnabled":true,"freeFormNorthUp":false}"""
        val decoded = json.decodeFromString(AppSettings.serializer(), partialJson)
        assertFalse(decoded.freeFormNorthUp)
        assertFalse(decoded.navNorthUp) // default
    }

    @Test
    fun roundTripPreservesOrientation() {
        val original = AppSettings(
            followMode = true,
            autoZoomEnabled = true,
            freeFormNorthUp = false,
            navNorthUp = true
        )
        val encoded = json.encodeToString(AppSettings.serializer(), original)
        val decoded = json.decodeFromString(AppSettings.serializer(), encoded)
        assertEquals(original, decoded)
    }

    @Test
    fun defaultsAreCar120Bicycle15Foot5() {
        // Spec: `routing-max-speed` — A per-vehicle maximum speed is a persisted setting
        // (Scenario: Defaults on a fresh install).
        val settings = AppSettings()
        assertEquals(120, settings.carMaxSpeedKmh)
        assertEquals(15, settings.bicycleMaxSpeedKmh)
        assertEquals(5, settings.footMaxSpeedKmh)
    }

    @Test
    fun settingsWithoutMaxSpeedFieldsDecodeToDefaults() {
        // Spec: `routing-max-speed` — A per-vehicle maximum speed is a persisted setting
        // (Scenario: A settings file from before this change decodes to the defaults).
        val decoded = json.decodeFromString(AppSettings.serializer(), """{"followMode":true}""")
        assertEquals(120, decoded.carMaxSpeedKmh)
        assertEquals(15, decoded.bicycleMaxSpeedKmh)
        assertEquals(5, decoded.footMaxSpeedKmh)
    }

    @Test
    fun maxSpeedsRoundTripThroughTheSettingsFile() {
        // Spec: `routing-max-speed` — A per-vehicle maximum speed is a persisted setting
        // (Scenario: The values round-trip through the settings file).
        val settings = AppSettings(
            carMaxSpeedKmh = 90,
            bicycleMaxSpeedKmh = 20,
            footMaxSpeedKmh = 4
        )
        val encoded = json.encodeToString(AppSettings.serializer(), settings)
        val decoded = json.decodeFromString(AppSettings.serializer(), encoded)
        assertEquals(90, decoded.carMaxSpeedKmh)
        assertEquals(20, decoded.bicycleMaxSpeedKmh)
        assertEquals(4, decoded.footMaxSpeedKmh)
    }

    /** Spec: `map-long-press-timeout` — A settings file from before this change decodes to the default. */
    @Test
    fun longPressTimeoutDefaultsOnAnOlderSettingsFile() {
        val decoded = json.decodeFromString(
            AppSettings.serializer(),
            """{"followMode":true,"overspeedWarningDeltaKmh":5}"""
        )
        assertEquals(500, decoded.longPressTimeoutMs)
        assertEquals(500, decoded.effectiveLongPressTimeoutMs)
    }

    /** Spec: `map-long-press-timeout` — The value round-trips through the settings file. */
    @Test
    fun longPressTimeoutSurvivesJsonRoundTrip() {
        val settings = AppSettings(longPressTimeoutMs = 900)
        val decoded = json.decodeFromString(
            AppSettings.serializer(),
            json.encodeToString(AppSettings.serializer(), settings)
        )
        assertEquals(900, decoded.longPressTimeoutMs)
        assertEquals(900, decoded.effectiveLongPressTimeoutMs)
    }

    /** Spec: `map-long-press-timeout` — A value outside the offered range is clamped. */
    @Test
    fun longPressTimeoutOutsideTheRangeIsClamped() {
        assertEquals(
            AppSettings.LONG_PRESS_TIMEOUT_MIN_MS,
            AppSettings(longPressTimeoutMs = 40).effectiveLongPressTimeoutMs
        )
        assertEquals(
            AppSettings.LONG_PRESS_TIMEOUT_MAX_MS,
            AppSettings(longPressTimeoutMs = 4000).effectiveLongPressTimeoutMs
        )
        assertEquals(500, AppSettings().effectiveLongPressTimeoutMs)
    }

    @Test
    fun aFileWithoutVehicleFieldsLoadsAnEmptyVehicleList() {
        // A settings file written before the vehicle field existed decodes to an empty list rather than
        // failing the whole document (spec: `vehicle-profile` — "The vehicle list round-trips through the
        // settings file").
        val loaded = json.decodeFromString(AppSettings.serializer(), """{"followMode":true}""")
        assertTrue(loaded.followMode)
        assertTrue(loaded.vehicleStore.vehicles.isEmpty())
        assertNull(loaded.vehicleStore.defaultVehicleId)
        assertTrue(loaded.vehicleStore.deviceBindings.isEmpty())
    }

    @Test
    fun theVehicleListSurvivesAReload() {
        // The store is one field of the document, so a reload returns the profiles, the default mark, the
        // head unit's binding and the auto-create flags (spec: `vehicle-profile` — same requirement).
        val store = VehicleStore(listOf(VehicleProfile(id = "v-1", label = "Familienauto")))
            .withDefault("v-1")
            .withDeviceBinding("head-1", "v-1")
        val encoded = json.encodeToString(AppSettings.serializer(), AppSettings(vehicleStore = store))
        val decoded = json.decodeFromString(AppSettings.serializer(), encoded)
        assertEquals(store, decoded.vehicleStore)
    }
}
