package com.naviveylin.core.vehicle

import kotlinx.serialization.json.Json
import java.util.UUID
/** Where a car session runs: on the head unit itself (AAOS) or projected from the phone (design D7). */
enum class CarSurface {
    AAOS,
    PROJECTION
}

/** The navigation profile the phone is running, as far as the vehicle choice cares. */
enum class NavigationProfile {
    CAR,
    BICYCLE,
    FOOT
}

/**
 * How a session's vehicle was chosen — the source both surfaces and the diagnostics line name (spec:
 * `vehicle-profile` — "The chosen vehicle is visible on both surfaces and on the diagnostics line").
 * [key] is what the diagnostics line and the car's row carry.
 */
enum class SelectionSource(val key: String) {
    /** The car reported a model a stored profile carries. */
    MODEL_MATCH("model-match"),

    /** The car reported no readable model and this AAOS head unit carries a binding. */
    THIS_HEAD_UNIT("this-head-unit"),

    /** No profile matched, so one was created from the car's model or for this surface. */
    CREATED("created"),

    /** The default vehicle was used. */
    DEFAULT("default"),

    /** A bicycle or a foot profile runs with no vehicle. */
    NONE("none")
}

/**
 * The car's own identity as the host reports it, or `null` when it reports none. The port keeps the
 * selection a pure function under test while `:auto` owns the host call (design D8).
 */
fun interface CarModelSource {
    suspend fun fetchModel(): CarModelIdentity?
}

/** A fresh vehicle id, injected so a case can predict the id a created profile carries. */
fun interface VehicleIdSource {
    fun newId(): String
}

/**
 * The one line a selection writes. Coordinate-free by `Logging.md`: a vehicle id, a source and a label
 * name no object, file or position.
 */
fun interface SelectionLog {
    fun line(message: String)
}

/** What a selection decided: the store as it stands afterwards, the vehicle for the session, and why. */
data class VehicleSelectionResult(
    val store: VehicleStore,
    val vehicleId: String?,
    val source: SelectionSource
) {
    /** The chosen profile, or null for a navigation profile that chooses none. */
    val vehicle: VehicleProfile? get() = store.vehicles.firstOrNull { it.id == vehicleId }
}

/**
 * Chooses the vehicle for a car session and for the phone (spec: `vehicle-profile` — "A car session
 * selects the vehicle the car identifies", "Phone car navigation uses the default vehicle").
 *
 * The order is the recorded decision of item #1785: a readable `CarInfo.fetchModel` identity match, or a
 * profile created from it; an unreadable model falls back to the AAOS device binding or the phone's
 * one-time profile; phone car navigation takes the default; bicycle and foot take none. A host that
 * negotiates a car app API level below 3 answers no model and counts as unreadable (design D6).
 */
class VehicleSelection(
    private val ids: VehicleIdSource = VehicleIdSource { UUID.randomUUID().toString() },
    private val log: SelectionLog = SelectionLog { },
    private val carApiLevel: Int = 3,
    private val projectionProfileLabel: String = "Telefon",
    private val headUnitProfileLabel: String = "Android Auto"
) {
    /**
     * The selection a car session starts with. [model] is the host's answer already fetched, or null when
     * the host reported none; [deviceId] is the head unit's `ANDROID_ID` on an AAOS surface.
     */
    fun selectForCarSession(
        store: VehicleStore,
        surface: CarSurface,
        deviceId: String? = null,
        model: CarModelIdentity? = null
    ): VehicleSelectionResult {
        val repaired = store.repaired()
        val readable = if (carApiLevel >= MIN_MODEL_API_LEVEL) model?.takeIf { it.isReadable } else null
        if (readable != null) {
            val matched = repaired.vehicles.firstOrNull { it.modelIdentity == readable }
            if (matched != null) return decided(repaired, matched.id, SelectionSource.MODEL_MATCH, session = true)
            val created = VehicleProfile(
                id = ids.newId(),
                label = readable.label,
                modelIdentity = readable
            )
            return decided(
                repaired.withVehicle(created).withDefault(created.id),
                created.id,
                SelectionSource.CREATED,
                session = true
            )
        }
        return when (surface) {
            CarSurface.AAOS -> selectOnHeadUnit(repaired, deviceId)
            CarSurface.PROJECTION -> selectOnProjection(repaired)
        }
    }

    /** The phone's choice: the default for the car profile, and none for bicycle or foot. */
    fun selectForPhoneNavigation(
        store: VehicleStore,
        profile: NavigationProfile
    ): VehicleSelectionResult {
        val repaired = store.repaired()
        if (profile != NavigationProfile.CAR) return decided(repaired, null, SelectionSource.NONE)
        val default = repaired.defaultVehicle
            ?: return decided(repaired, null, SelectionSource.NONE)
        return decided(repaired, default.id, SelectionSource.DEFAULT)
    }

    private fun selectOnHeadUnit(store: VehicleStore, deviceId: String?): VehicleSelectionResult {
        val bound = deviceId?.let { store.deviceBindings[it] }
        val boundProfile = bound?.let { id -> store.vehicles.firstOrNull { it.id == id } }
        if (boundProfile != null) {
            return decided(store, boundProfile.id, SelectionSource.THIS_HEAD_UNIT, session = true)
        }
        val created = VehicleProfile(id = ids.newId(), label = headUnitProfileLabel)
        val withProfile = store.withVehicle(created).withDefault(created.id)
        val boundStore = deviceId
            ?.let { withProfile.withDeviceBinding(it, created.id) }
            ?.copy(autoCreateFlags = withProfile.autoCreateFlags.copy(aaosProfileCreated = true))
            ?: withProfile
        return decided(boundStore, created.id, SelectionSource.CREATED, session = true)
    }

    private fun selectOnProjection(store: VehicleStore): VehicleSelectionResult {
        if (!store.autoCreateFlags.projectionProfileCreated) {
            val created = VehicleProfile(id = ids.newId(), label = projectionProfileLabel)
            val withProfile = store
                .withVehicle(created)
                .withDefault(created.id)
                .copy(autoCreateFlags = store.autoCreateFlags.copy(projectionProfileCreated = true))
            return decided(withProfile, created.id, SelectionSource.CREATED, session = true)
        }
        val default = store.defaultVehicle
            ?: return decided(store, null, SelectionSource.NONE, session = true)
        return decided(store, default.id, SelectionSource.DEFAULT, session = true)
    }

    private fun decided(
        store: VehicleStore,
        vehicleId: String?,
        source: SelectionSource,
        session: Boolean = false
    ): VehicleSelectionResult {
        val storeAfterwards = if (session) store.withSessionVehicle(vehicleId) else store
        val result = VehicleSelectionResult(storeAfterwards.repaired(), vehicleId, source)
        log.line(
            "vehicle: selected id=${vehicleId ?: "-"} source=${source.key} " +
                "label=${result.vehicle?.label ?: "-"}"
        )
        return result
    }

    companion object {
        /** Car App Library level that first answers `CarInfo.fetchModel` (design D6). */
        const val MIN_MODEL_API_LEVEL = 3
    }
}

/**
 * The settings text a [VehicleStore] crosses the process boundary in: `:core`'s `port` package may import a
 * `concept` and nothing else, so `AutoSettings` carries the store as this text rather than as the type
 * (spec `package-structure`; spec: `vehicle-profile`). Unknown keys survive: the decode is lenient, so a
 * settings file written by a newer build still loads here.
 */
object VehicleStoreCodec {
    private val json = Json { ignoreUnknownKeys = true }

    /** The store as the settings file holds it. */
    fun encode(store: VehicleStore): String =
        json.encodeToString(VehicleStore.serializer(), store)

    /** The store a settings text holds; blank or unreadable text is the empty store. */
    fun decode(text: String): VehicleStore {
        if (text.isBlank()) return VehicleStore()
        return runCatching { json.decodeFromString(VehicleStore.serializer(), text) }
            .getOrElse { VehicleStore() }
    }
}
