package com.naviveylin.settings

import com.naviveylin.data.AmbientLightSensitivity
import com.naviveylin.core.vehicle.VehicleStore
import android.content.Context
import android.util.Log
import com.naviveylin.mapsource.StoredMapUpdate
import dagger.hilt.android.qualifiers.ApplicationContext
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.booleanOrNull
import java.io.File
import javax.inject.Inject
import javax.inject.Singleton

/** Dark mode preference: force on, force off, or follow the environment. */
@Serializable
enum class DarkModePreference {
    ON,
    OFF,
    AUTOMATIC
}

/** Map rendering strategy: tile-cached geographic tiles, or direct full-viewport native render. */
@Serializable
enum class RenderMode {
    TILES,
    DIRECT
}

/** User settings persisted to a JSON file. */
@Serializable
data class AppSettings(
    val followMode: Boolean = false,
    val autoZoomEnabled: Boolean = true,
    val freeFormNorthUp: Boolean = true,
    val navNorthUp: Boolean = false,
    val keepScreenOn: Boolean = true,
    val darkMode: DarkModePreference = DarkModePreference.AUTOMATIC,
    val ambientLightSensitivity: AmbientLightSensitivity = AmbientLightSensitivity.OFF,
    val laneHintsEnabled: Boolean = true,
    val renderMode: RenderMode = RenderMode.TILES,
    val styleSheet: String = "standard",
    /**
     * Draw the vector symbol of a map style entry that carries both a raster icon and a symbol,
     * instead of its raster icon (spec: `map-styles` — Icon-versus-symbol preference is a persisted
     * phone setting). `false` keeps the raster icon in precedence, which is the behavior before this
     * setting existed. Phone-only control; the car surface renders the same persisted value. Additive
     * with a default, so a settings file written before the field existed decodes to `false`.
     */
    val preferSymbolPoiIcons: Boolean = false,
    /**
     * The map source the user selected (spec: `map-source-selection` — "Map source is a
     * registered, persisted choice"): the name of a `MapSourceKind`, so settings written
     * before this change decode to the built-in provider and keep today's behaviour.
     */
    val mapSourceKind: String = com.naviveylin.core.mapsource.port.MapSourceKind.BUILT_IN_PROVIDER.name,
    /**
     * Base URL of the repository source, empty until the user entered one. Only read when
     * [mapSourceKind] selects the repository source (spec: `map-source-selection` — "Base URL of
     * the repository source is validated before use").
     */
    val mapRepositoryUrl: String = "",
    /**
     * Overspeed warning delta (km/h): the badge warns when `current >= max +
     * delta`. Single global value shared with Android Auto (spec:
     * map-speed-widget — Overspeed warning color; auto-map-layout). Range
     * 0-30, default 5.
     */
    val overspeedWarningDeltaKmh: Int = 5,
    /**
     * The map's long-press duration in ms (spec: `map-long-press-timeout` — The long-press timeout is a
     * persisted setting): the time a finger must rest on the map before the candidate picker opens.
     * Default [LONG_PRESS_TIMEOUT_DEFAULT_MS] — the platform's own long-press timeout and the value the
     * gesture handler carried before this setting existed, so a settings file written before the field
     * decodes to today's behaviour. Phone-only: no car surface has a long-press gesture. Read through
     * [effectiveLongPressTimeoutMs], which clamps a hand-edited file to the offered range.
     */
    val longPressTimeoutMs: Int = LONG_PRESS_TIMEOUT_DEFAULT_MS,
    /**
     * The car's usual maximum speed in km/h (spec: `routing-max-speed` — A per-vehicle maximum speed is a
     * persisted setting). One value serves both surfaces: the phone's options sheet edits it and every
     * routing calculation for the car reads it, including the car's own destinations. Range 30-160,
     * default 120 — the speed the native bridge used before this setting existed, so a settings file
     * written before the field decodes to today's behaviour. Additive with a default.
     */
    val carMaxSpeedKmh: Int = 120,
    /**
     * The bicycle's usual maximum speed in km/h (spec: `routing-max-speed`). The native profile applies it
     * as the flat speed of every cycleway, not as a ceiling, so it changes both the route and the
     * duration. Range 5-40, default 15. Additive with a default.
     */
    val bicycleMaxSpeedKmh: Int = 15,
    /**
     * The pedestrian's usual maximum speed in km/h (spec: `routing-max-speed`). Like the bicycle value it
     * is the flat speed of every foot-routable way, not a ceiling. Range 2-15, default 5. Additive with a
     * default.
     */
    val footMaxSpeedKmh: Int = 5,
    /**
     * Avoid toll roads (spec: `routing-avoidance` — Avoidance is a persisted per-vehicle-independent
     * setting). Not per vehicle: a user who avoids tolls avoids them in every profile. `false` keeps
     * the route the app calculated before the field existed, so an older settings file decodes to
     * today's behaviour. Phone-edited, read by both surfaces. On a map database whose import recorded
     * no toll information the switch changes nothing, by design.
     */
    val avoidTolls: Boolean = false,
    /** Avoid ferry routes (spec: `routing-avoidance`). `false` is the pre-setting behaviour. */
    val avoidFerries: Boolean = false,
    /**
     * Avoid unpaved roads (spec: `routing-avoidance`). `false` is the pre-setting behaviour. The native
     * profile acts on graded roads, so this changes a route only where the map data records a grade.
     */
    val avoidUnpaved: Boolean = false,
    /**
     * Speak turn-by-turn guidance for navigation **on the phone** (spec: `voice-guidance` — The voice
     * switch is per surface, persisted and on by default). `true` is the behaviour before the switch
     * existed, so a settings file written earlier decodes to today's speech. The car speaks by its own
     * [autoVoiceGuidanceEnabled], so silencing one surface never silences the other.
     */
    val voiceGuidanceEnabled: Boolean = true,
    /**
     * Speak turn-by-turn guidance for navigation **on Android Auto** (spec: `voice-guidance` — The voice
     * switch is per surface). The car's own value from its first start; unlike the vehicle anchors it
     * inherits nothing, because its default is already the behaviour before the switch existed.
     */
    val autoVoiceGuidanceEnabled: Boolean = true,
    /**
     * Announce a lost or restored GPS signal (spec: `voice-guidance` — GPS announcements are one shared
     * switch, off by default). One value for both surfaces, edited from either. `false` is the behaviour
     * before the switch existed: navigation speaks turns only.
     */
    val announceGpsState: Boolean = false,
    /**
     * Vehicle anchor preset for navigation **on the phone** (spec: smooth-follow —
     * Vehicle position anchor in follow mode). Persisted as the preset's stable id
     * (see `VehicleAnchorPosition` in `:core`); default `"center"`. The anchors are
     * stored per surface: Android Auto keeps its own values in
     * [autoRoutingAnchorId]/[autoFreeDrivingAnchorId], because the regions its
     * surface covers differ from the phone's.
     */
    val routingAnchorId: String = com.naviveylin.core.geometry.VehicleAnchorPosition.DEFAULT.id,
    /**
     * Vehicle anchor preset for free driving **on the phone** (spec: smooth-follow —
     * Vehicle position anchor in follow mode). Persisted as the preset's stable id;
     * default `"center"`.
     */
    val freeDrivingAnchorId: String = com.naviveylin.core.geometry.VehicleAnchorPosition.DEFAULT.id,
    /**
     * Android Auto's OWN routing anchor. `null` means "not configured on the car
     * yet": the car then inherits [routingAnchorId] (the pre-split behavior), so
     * settings written before the per-surface split need no migration. The first
     * anchor chosen on the car freezes this value (spec: auto-map-layout —
     * "Car falls back to the phone value until configured on the car").
     */
    val autoRoutingAnchorId: String? = null,
    /** Android Auto's own free-driving anchor; `null` = inherit [freeDrivingAnchorId]. */
    val autoFreeDrivingAnchorId: String? = null,
    /**
     * The colour the active route's fill is drawn in during daylight presentation, as a stylesheet
     * hex (`#rrggbb` / `#rrggbbaa`), or `null` for the stylesheet's own default (spec:
     * `route-appearance` — The active route's colour is the user's choice). Chosen on the phone and
     * read by the car from the same value; the renderer takes it as the route way's ColorFeature, so
     * a change costs one frame. Additive with a default, so an older settings file decodes to the
     * stylesheet default.
     */
    val routeColourDay: String? = null,
    /**
     * The colour the active route's fill is drawn in during dark presentation, or `null` for the
     * stylesheet's own default (spec: `route-appearance`). Same value both surfaces read.
     */
    val routeColourNight: String? = null,
    /**
     * The map database the phone opened last (spec: `start-map-selection` — the last opened map is
     * reopened at the next start). Phone-only: the car renders every installed database and never
     * reads this value. `null` until a map has been opened on this install, and also for a settings
     * file written before this field existed — the start map then falls back to the deterministic
     * pick. Additive with a default, so an older settings file and an older build both keep working.
     */
    val lastMapPath: String? = null,
    /**
     * When the last **completed** repository update check ran (epoch milliseconds), `0` when none has.
     *
     * A check that did not complete leaves this value alone, so the next app start retries it instead of
     * the user losing a day (spec: `map-updates` — "The app checks for newer repository map data once a
     * day"). Additive with a default, so a settings file written before the field existed decodes to
     * "never checked".
     */
    val mapUpdateCheckAt: Long = 0L,
    /**
     * The installations the last completed check found an update for.
     *
     * Replaced as a whole by each completed check and pruned of anything no longer installed when it is
     * read, so a deleted map cannot leave a stale row (spec: `map-updates` — "The check result survives a
     * restart", "A stale result is replaced, not merged"). Additive with a default.
     */
    val mapUpdates: List<StoredMapUpdate> = emptyList(),
    /**
     * The vehicle side of this document: the stored profiles, the one default vehicle, the per-device
     * bindings of an AAOS head unit, the auto-create flags and the running session's vehicle (spec:
     * `vehicle-profile` — "The vehicle list round-trips through the settings file"). One field rather than
     * four, so the "exactly one default" rule is repaired in one place: [SettingsStorage]'s reader returns
     * the document with `vehicleStore.repaired()`. Additive with a default, so a settings file written
     * before the field existed decodes to an empty list.
     */
    val vehicleStore: VehicleStore = VehicleStore()
) {
    /**
     * The long-press duration the map actually uses: [longPressTimeoutMs] clamped to
     * [LONG_PRESS_TIMEOUT_MIN_MS]..[LONG_PRESS_TIMEOUT_MAX_MS], so a value written by hand or restored
     * from an old backup can never install a timeout the options sheet cannot show
     * (spec: `map-long-press-timeout` — A value outside the offered range is clamped). The sheet's
     * [LONG_PRESS_TIMEOUT_STEP_MS] granularity is the slider's, not this reader's.
     */
    val effectiveLongPressTimeoutMs: Int
        get() = clampLongPressTimeoutMs(longPressTimeoutMs)

    companion object {
        /** Default long-press duration (ms): the platform's own long-press timeout. */
        const val LONG_PRESS_TIMEOUT_DEFAULT_MS = 500

        /** Shortest long-press duration the options sheet offers (ms). */
        const val LONG_PRESS_TIMEOUT_MIN_MS = 250

        /** Longest long-press duration the options sheet offers (ms). */
        const val LONG_PRESS_TIMEOUT_MAX_MS = 1000

        /** Step of the options sheet's long-press slider (ms). */
        const val LONG_PRESS_TIMEOUT_STEP_MS = 50
    }
}

/** Clamp [ms] to the offered long-press range (spec: `map-long-press-timeout`). */
fun clampLongPressTimeoutMs(ms: Int): Int = ms.coerceIn(
    AppSettings.LONG_PRESS_TIMEOUT_MIN_MS,
    AppSettings.LONG_PRESS_TIMEOUT_MAX_MS
)

/** Persists [AppSettings] to a JSON file in app internal storage. */
@Singleton
class SettingsStorage @Inject constructor(
    @param:ApplicationContext private val context: Context
) {
    /** Dispatcher for file IO; swapped to a test dispatcher in unit tests. */
    internal var ioDispatcher: CoroutineDispatcher = Dispatchers.IO

    /**
     * Serializes every read-modify-write on the settings file (spec:
     * `settings-persistence`). Guarded here rather than at the call sites because
     * two surfaces (phone settings sheet, car preferences) write the same file in
     * one process, and each write is a whole-document rewrite.
     */
    private val writeMutex = Mutex()

    private val file: File
        get() = File(context.filesDir, "maps/settings.json")

    /**
     * Apply [transform] to the current persisted settings as one transaction
     * (spec: `settings-persistence` — Settings writes are serialized
     * read-modify-write transactions): no other write can interleave between the
     * read and the write, so a writer only ever persists the fields it owns on top
     * of every update that completed before it.
     *
     * A failing write is non-fatal: the error is logged and the previous file
     * content stays (the caller keeps its in-memory value).
     */
    suspend fun update(transform: (AppSettings) -> AppSettings) {
        withContext(ioDispatcher) {
            writeMutex.withLock {
                writeToDisk(transform(readFromDisk()))
            }
        }
    }

    /**
     * Persist a whole document. Routed through [update] so it cannot interleave
     * with a partial update; prefer [update] for writers that own only some
     * fields.
     */
    suspend fun save(settings: AppSettings) = update { settings }

    suspend fun load(): AppSettings = withContext(ioDispatcher) {
        // Under the same lock as the writes: a read must never observe a
        // half-truncated file (which would decode as defaults and then be
        // persisted by the next write).
        writeMutex.withLock { readFromDisk() }
    }

    /**
     * The current settings, read on the caller's dispatcher.
     *
     * For a caller that is already on a background dispatcher and must not add a suspension point to
     * work a test scheduler drives — a routing calculation resolves the vehicle's maximum speed this
     * way (spec: `routing-max-speed` — Every calculation path carries the vehicle's maximum speed),
     * because the calculation is driven to completion by draining that scheduler and a hop to
     * [ioDispatcher] would leave the route waiting for a dispatcher the test never advances.
     *
     * It takes the same lock as [load], so the "never read a half-written file" guarantee is
     * unchanged; it is the *dispatcher hop* that is dropped, not the lock. A caller on the main
     * thread uses [load] instead.
     */
    suspend fun loadOnCallerDispatcher(): AppSettings = writeMutex.withLock { readFromDisk() }

    private fun readFromDisk(): AppSettings {
        if (!file.exists()) return AppSettings()
        return try {
            // One-time normalization of the legacy boolean field (pre-sensitivity
            // versions): true -> HIGH, false -> OFF. The re-encoded text still
            // decodes through the regular serializer; unknown keys are ignored.
            json.decodeFromString(AppSettings.serializer(), migrateLegacySettings(file.readText()))
                // The "exactly one vehicle is the default" rule is repaired on every load, so a
                // hand-edited file or a dangling id never reaches a reader (design D5).
                .let { loaded -> loaded.copy(vehicleStore = loaded.vehicleStore.repaired()) }
        } catch (e: Exception) {
            Log.w(TAG, "Failed to load settings, using defaults", e)
            AppSettings()
        }
    }

    private fun writeToDisk(settings: AppSettings) {
        try {
            file.parentFile?.mkdirs()
            file.writeText(json.encodeToString(AppSettings.serializer(), settings))
        } catch (e: Exception) {
            Log.e(TAG, "Failed to save settings", e)
        }
    }

    companion object {
        private const val TAG = "SettingsStorage"
    }
}

/**
 * Normalize an old settings file whose ambient light option was a boolean
 * (`ambientLightDarkMode`) to the current enum field
 * (`ambientLightSensitivity`): `true -> "HIGH"`, `false -> "OFF"`. Non-JSON
 * or already-normalized input passes through unchanged, so the regular
 * serializer defaults handle missing keys.
 */
internal fun migrateLegacySettings(raw: String): String {
    val element = runCatching { json.parseToJsonElement(raw) }.getOrNull() ?: return raw
    if (element !is JsonObject) return raw
    val legacy = element["ambientLightDarkMode"] ?: return raw
    val enabled = (legacy as? JsonPrimitive)?.booleanOrNull ?: return raw
    val migrated = element.filterKeys { it != "ambientLightDarkMode" } +
        ("ambientLightSensitivity" to JsonPrimitive(if (enabled) "HIGH" else "OFF"))
    return json.encodeToString(JsonObject.serializer(), JsonObject(migrated))
}

/** JSON instance shared by [SettingsStorage] and the legacy migration helper. */
private val json = Json { ignoreUnknownKeys = true }
