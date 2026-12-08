package com.naviveylin.core.guidance

import com.framstag.libosmscout.client.RouteEntry

/**
 * The route's length in metres (spec: `osmscout-jni` — One route length for a calculated route).
 *
 * This is the one place a surface reads a route's total length from, so the card's statistic, the
 * step list and the route summary cannot state two lengths for one route again (design D3 of
 * `fix-route-length-disagreement`: the bridge published the router's own distance while the list
 * summed the description's legs, and the two disagreed by up to 45 %, 2026-10-05).
 *
 * The legs of the route's structured steps are the source — they are what the rows fold, so the
 * displayed total is literally the number the list below it adds up to. The native total
 * ([RouteEntry.distance]) is the fallback for a route that carries no steps or none with a leg.
 */
public fun routeLengthMeters(route: RouteEntry): Double {
    val steps = route.steps
    if (steps != null && steps.isNotEmpty()) {
        val sum = steps.sumOf { it.legDistance }
        if (sum > 0.0) return sum
    }
    return route.distance
}