package com.naviveylin.core.port

/**
 * Car-relevant subset of the app's persisted settings, shared with the
 * Android Auto process.
 *
 * Mirrors the fields of the phone app's [AppSettings] (see `:app`
 * `SettingsStorage`); [darkMode] and [renderMode] are carried as `String`
 * values matching the app enums' names so `:core` stays free of `:app` types.
 */
data class AutoSettings(
    val followMode: Boolean = false,
    val autoZoomEnabled: Boolean = true,
    val freeFormNorthUp: Boolean = true,
    val navNorthUp: Boolean = false,
    val darkMode: String = "AUTOMATIC",
    val laneHintsEnabled: Boolean = true,
    val renderMode: String = "TILES",
    val styleSheet: String = "standard",
    /**
     * Overspeed warning delta (km/h, 0-30, default 5): the speed badge warns
     * when `current >= max + delta`. Same global value as the phone app's
     * setting, so both surfaces warn identically.
     */
    val overspeedWarningDeltaKmh: Int = 5,
    /**
     * Speak turn-by-turn guidance for navigation **on Android Auto** (spec: `voice-guidance` — The voice
     * switch is per surface, persisted and on by default). The car's own value: the phone's switch is a
     * separate field, so a driver who silences the phone keeps the car speaking.
     */
    val voiceGuidanceEnabled: Boolean = true,
    /**
     * Announce a lost or restored GPS signal (spec: `voice-guidance` — GPS announcements are one shared
     * switch, off by default). One value shared by both surfaces, so a change in the car is the value the
     * phone reads.
     */
    val announceGpsState: Boolean = false,
    /**
     * Vehicle anchor preset for routing **on Android Auto** (spec:
     * auto/navigation-view — Vehicle anchor during navigation), resolved for this
     * read: the car's own value when it has one, else the phone's value it inherits
     * until an anchor is chosen on the car. Persisted as the preset's stable id
     * (see [com.naviveylin.core.geometry.VehicleAnchorPosition]), default `"center"`.
     */
    val routingAnchorId: String = com.naviveylin.core.geometry.VehicleAnchorPosition.DEFAULT.id,
    /**
     * Vehicle anchor preset for free driving **on Android Auto** (spec:
     * auto/free-driving — Follow mode activated), resolved the same way as
     * [routingAnchorId].
     */
    val freeDrivingAnchorId: String = com.naviveylin.core.geometry.VehicleAnchorPosition.DEFAULT.id,
    /**
     * The active route's daylight fill colour as a stylesheet hex, or `null` for the stylesheet's
     * own default (spec: `route-appearance` — Both surfaces draw the route with the same colours).
     */
    val routeColourDay: String? = null,
    /** The active route's dark fill colour as a stylesheet hex, or `null` for the stylesheet default. */
    val routeColourNight: String? = null,
    /**
     * The vehicle side of the shared document, carried as the settings file stores it: `VehicleStore`
     * encoded by [VehicleStoreCodec], because a `port` package may import a `concept` and nothing else
     * (`architecture/structure.tsv`, spec `package-structure`). The car session decodes it, selects from it
     * and writes it back, so a profile created on the car is one the phone's vehicle topic then lists
     * (spec: `vehicle-profile` — "A car session selects the vehicle the car identifies").
     */
    val vehicleStoreJson: String = ""
)
