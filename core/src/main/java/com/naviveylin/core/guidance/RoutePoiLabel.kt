package com.naviveylin.core.guidance

import com.framstag.libosmscout.client.RouteStep

/**
 * The kind of place a route POI label names. One value today; the enum is what lets a later kind
 * (rest area, charging station) reuse the selector, the window and both surfaces without a second model
 * (design D6 of `the-passed-place-becomes-a-map-label`).
 */
enum class RoutePoiLabelKind {
    /** A named place the route passes, published by the router's `routingPOI` group. */
    PASSED_PLACE
}

/**
 * One route POI the map can label: the name a pill shows, the published node position it is anchored at,
 * and its along-route offset — the [RouteStep.distanceFromStart] of the step that carries it
 * (spec: `route-poi-label` — The route POI label names the next named place ahead).
 *
 * The value is immutable and the selection hands back a list, so a later kind adds entries without
 * touching a surface (decision recorded on issue #1825).
 */
data class RoutePoiLabel(
    val name: String,
    val lat: Double,
    val lon: Double,
    val alongRouteOffset: Double,
    val kind: RoutePoiLabelKind = RoutePoiLabelKind.PASSED_PLACE
)

/**
 * How long before the POI the label appears, in seconds, and the live speed below which the leg's planned
 * speed stands in for the GPS speed (spec: `route-poi-label` — The route POI label shows only in the last
 * ten seconds before passing).
 */
const val ROUTE_POI_LABEL_LEAD_SECONDS: Double = 10.0

/** The live speed below which the GPS value is no speed at all, in km/h. */
const val ROUTE_POI_LABEL_MIN_LIVE_SPEED_KMH: Double = 5.0

/**
 * The step the vehicle is working on: the manoeuvre live guidance announced, else the published step the
 * state's index points at — the same rule the car's instruction mapper applies
 * (`NavigationTemplateMapper.kt:229`).
 */
fun currentRouteStep(state: NavigationState): RouteStep? =
    state.nextStep ?: state.steps.getOrNull(state.currentStepIndex)

/**
 * The vehicle's position along the route in metres, from the live step's node distance minus the distance
 * it still has to travel — `null` when the state carries no step or a value that is not a number.
 */
fun vehicleAlongRouteMeters(state: NavigationState): Double? {
    val step = currentRouteStep(state) ?: return null
    val along = step.distanceFromStart - step.remainingMeters
    return along.takeIf { !it.isNaN() && it.isFinite() }
}

/** Every named route POI strictly ahead of [alongRouteMeters], nearest first. */
fun routePoiLabelsAhead(
    route: List<RouteStep>,
    alongRouteMeters: Double
): List<RoutePoiLabel> = route
    .mapNotNull { step ->
        val name = step.poi?.placeName() ?: return@mapNotNull null
        if (step.distanceFromStart <= alongRouteMeters) return@mapNotNull null
        RoutePoiLabel(
            name = name,
            lat = step.lat,
            lon = step.lon,
            alongRouteOffset = step.distanceFromStart
        )
    }
    .sortedBy { it.alongRouteOffset }

/**
 * The speed the ten-second window is computed with, in metres per second: the live GPS speed when it is a
 * finite value at or above [ROUTE_POI_LABEL_MIN_LIVE_SPEED_KMH], else the current leg's planned speed
 * (`legDistance / legTime`). `null` when neither is a usable speed.
 */
fun routePoiLabelSpeedMps(state: NavigationState): Double? {
    val live = state.currentSpeedKmH
    if (live.isFinite() && live >= ROUTE_POI_LABEL_MIN_LIVE_SPEED_KMH) return live / 3.6
    val step = currentRouteStep(state) ?: return null
    if (step.legTime <= 0.0) return null
    return (step.legDistance / step.legTime).takeIf { it.isFinite() && it > 0.0 }
}

/**
 * The route POI labels a map surface draws now: no entry unless navigation is active and on route, the
 * vehicle has a position, and the next named POI ahead is at most [ROUTE_POI_LABEL_LEAD_SECONDS] away at
 * [routePoiLabelSpeedMps] — so a POI the vehicle has passed is never selected again
 * (spec: `route-poi-label` — The route POI label shows only in the last ten seconds before passing).
 */
fun routePoiLabels(state: NavigationState): List<RoutePoiLabel> {
    if (!state.isNavigating || state.isOffRoute || state.isRerouting) return emptyList()
    val along = vehicleAlongRouteMeters(state) ?: return emptyList()
    val next = routePoiLabelsAhead(state.steps, along).firstOrNull() ?: return emptyList()
    val speedMps = routePoiLabelSpeedMps(state) ?: return emptyList()
    val secondsToPoi = (next.alongRouteOffset - along) / speedMps
    return if (secondsToPoi <= ROUTE_POI_LABEL_LEAD_SECONDS) listOf(next) else emptyList()
}
