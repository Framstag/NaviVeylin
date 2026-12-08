package com.naviveylin.ui.route

import com.naviveylin.feature.route.StepAnchor
import com.framstag.libosmscout.client.LocationEntry
import com.framstag.libosmscout.client.RouteEntry
import com.framstag.libosmscout.client.Vehicle
import com.naviveylin.R
import com.naviveylin.core.guidance.NavigationFailure
import com.naviveylin.core.search.SearchReference

enum class RouteOverlayAnchor { EXPANDED, COMPACT }

/**
 * One row of the route panel's step list, as the panel renders it.
 *
 * The row is derived from the route's structured steps (spec: `route-analysis` — Rows are derived
 * from the route's steps) and its text is localized from the manoeuvre's own values (spec:
 * `turn-instruction-localization` — Route analysis rows are localized from the step model).
 *
 * [distanceMeters] and [durationSeconds] are the run from the previous row's manoeuvre to this one,
 * folded over every step the row absorbed (spec: `osmscout-jni` — A calculated route publishes
 * structured route steps), formatted by the app with the shared formatters. Zero means "unknown":
 * the route's start line owns a zero-length leg, and a row without values shows none - never a
 * neighbour's and never the last geometry edge before its manoeuvre (owner finding, 2026-10-04:
 * "14 m" and "2 s" for one step of a 17,3 km route).
 *
 * [turnType], [kind] and [roundaboutExit] are the manoeuvre's own fields: the icon is chosen from
 * them, never from the row's text.
 */
data class RouteStepDisplay(
    val instruction: String,
    val distanceMeters: Double = 0.0,   // leg distance in metres, 0 = unknown
    val durationSeconds: Double = 0.0,  // leg travel time in seconds, 0 = unknown
    val turnType: com.framstag.libosmscout.client.TurnType =
        com.framstag.libosmscout.client.TurnType.STRAIGHT_ON,
    val kind: com.framstag.libosmscout.client.RouteStep.Kind =
        com.framstag.libosmscout.client.RouteStep.Kind.UNKNOWN,
    val roundaboutExit: Int? = null
) {
    /** Whether this row carries leg values at all. */
    val hasLegValues: Boolean
        get() = distanceMeters > 0.0 || durationSeconds > 0.0
}

data class RoutePanelUiState(
    val startLocation: LocationEntry? = null,
    val destLocation: LocationEntry? = null,
    val vehicle: Vehicle = Vehicle.CAR,
    val routeState: RouteState = RouteState.Idle,
    val routeEntry: RouteEntry? = null,
    val routeSteps: List<RouteStepDisplay> = emptyList(),
    val error: String? = null,
    /**
     * The failure behind the last route request, as the typed value the panel words and acts on
     * (spec: `routing-failure-reporting` — A failed route calculation reports a reason). [error] is
     * its rendered form and is being retired in its favour. Null while no failure is set.
     */
    val routeFailure: NavigationFailure? = null,
    /**
     * True when the last route request was refused because the precise location
     * grant is missing (spec: `location-permissions` — Starting navigation requires
     * precise location). Drives the phone's upgrade dialog; cleared when the route
     * is calculated or the user dismisses the dialog.
     */
    val preciseLocationRequired: Boolean = false,
    val activeField: ActiveField = ActiveField.NONE,
    val searchQuery: String = "",
    val searchResults: List<LocationEntry> = emptyList(),
    val isSearching: Boolean = false,
    /**
     * Point the current start/destination result list was ranked and measured
     * against — the last known GPS fix, else the map center the screen reported
     * (spec: search-result-ranking — "Distance reference for ordering and
     * display"), null when neither is available.
     */
    val searchReference: SearchReference? = null,
    val gpsAvailable: Boolean = false,
    val activeStepIndex: Int? = null,
    val isNavigating: Boolean = false,
    /**
     * Manoeuvre positions of the current route's steps, index-aligned with
     * [routeSteps] (spec: `route-analysis`). Empty when the route carries no
     * positions, in which case no step can be located on the map.
     */
    val stepAnchors: List<StepAnchor> = emptyList(),
    /**
     * The overlay's current anchor (spec: `route-planning-session` — Session overlay
     * anchors (max and min)). Reported by the overlay as the user collapses or expands it,
     * and read by the map for the fit's free area. Defaults to the anchor a session opens
     * in; the card reports its real height as soon as it is composed.
     */
    val overlayAnchor: RouteOverlayAnchor = RouteOverlayAnchor.COMPACT,
    /**
     * The step the user is analysing, or null when no step is selected (spec:
     * `route-analysis`).
     */
    val analysedStepIndex: Int? = null,
    /**
     * Polyline vertex range of the analysed step, both ends inclusive; null when
     * no step is analysed or the step has no locatable position.
     */
    val analysedSegment: IntRange? = null
)

data class RouteResult(
    val routeLats: DoubleArray,
    val routeLons: DoubleArray,
    val startLat: Double,
    val startLon: Double,
    val destLat: Double,
    val destLon: Double
) {
    override fun equals(other: Any?): Boolean {
        if (this === other) return true
        if (other !is RouteResult) return false
        return startLat == other.startLat && startLon == other.startLon &&
                destLat == other.destLat && destLon == other.destLon &&
                routeLats.contentEquals(other.routeLats) &&
                routeLons.contentEquals(other.routeLons)
    }

    override fun hashCode(): Int {
        var result = routeLats.contentHashCode()
        result = 31 * result + routeLons.contentHashCode()
        result = 31 * result + startLat.hashCode()
        result = 31 * result + startLon.hashCode()
        result = 31 * result + destLat.hashCode()
        result = 31 * result + destLon.hashCode()
        return result
    }
}
