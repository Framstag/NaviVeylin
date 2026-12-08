package com.naviveylin.navigation

import com.naviveylin.feature.navigation.*
import android.content.Context
import android.util.Log
import com.framstag.libosmscout.client.CurrentRoadInfo
import com.framstag.libosmscout.client.NavigationPosition
import com.framstag.libosmscout.client.RouteCallback
import com.framstag.libosmscout.client.RouteEntry
import com.framstag.libosmscout.client.RouteStep
import com.framstag.libosmscout.client.Vehicle
import com.naviveylin.core.diagnostics.DiagnosticsLog
import com.naviveylin.core.guidance.FailureReason
import com.naviveylin.core.guidance.NavigationFailure
import com.naviveylin.core.guidance.NavigationState
import com.naviveylin.data.routingProfileFor
import com.naviveylin.core.guidance.navigationFailureOf
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlin.math.cos
import kotlin.math.sin
import com.naviveylin.feature.navigation.VoiceAnnouncementKind
import com.naviveylin.feature.navigation.VoiceAnnouncementOutcome
import com.naviveylin.feature.navigation.VoiceAnnouncementReason
import com.naviveylin.feature.navigation.voiceAnnouncementLine
import com.naviveylin.feature.navigation.nextStepIndex
import com.naviveylin.feature.navigation.distanceToPolyline
internal fun NavigationEngine.calculateAndStart(

    startLat: Double,
    startLon: Double,
    destLat: Double,
    destLon: Double,
    vehicle: Vehicle,
    fromReroute: Boolean
) {
    // Lease ownership belongs to the attempt that took it: a surface-less acquisition
    // leases GPS for its start position (`navigateTo`), while a reroute reuses the lease
    // the running navigation holds (`startInternal`) — releasing the latter would starve
    // live guidance (spec: `navigation-engine` — A failed route attempt releases only the
    // lease it took). Read here, on the thread every entry point runs on, so the decision
    // is taken before either failure handler can observe a changed navigation state.
    val ownsLease = !_state.value.isNavigating
    val token = calculationTracker.beginCalculation(
        destLat, destLon, if (fromReroute) "reroute" else "acquisition"
    )
    scope.launch(dispatchers.compute) {
        try {
            // The profile every calculation uses: the calculation vehicle's own stored maximum speed
            // and the stored avoidance choices, read here so the reroute of a running session and a
            // fresh acquisition both use them (spec: `routing-max-speed`; spec: `routing-avoidance` —
            // One builder produces the profile every calculation uses), and so a slider change cannot
            // alter a route already calculated.
            val profile = settingsStorage.loadOnCallerDispatcher().routingProfileFor(vehicle)
            client.get().calculateRouteWithProfile(
                startLat, startLon, destLat, destLon, profile,
                object : RouteCallback {
                    override fun onProgress(percent: Int) {
                        // Called from the routing thread (rate-limited in native,
                        // see JavaRoutingProgress): the state write is marshalled to
                        // the dispatcher that owns navigation-state publication
                        // (guidelines/Design.md §4).
                        scope.launch(Dispatchers.Main) {
                            calculationTracker.publishCalculationProgress(token, percent)
                        }
                    }

                    override fun onSuccess(route: RouteEntry) {
                        scope.launch(Dispatchers.Main) {
                            // A superseded calculation must not start navigation: its
                            // route handle is already invalid (native: a handle is valid
                            // only until the next calculation) and the driver asked for
                            // the newer destination last (spec: `route-calculation-feedback`
                            // — A superseded calculation never clears the live
                            // calculation's state).
                            if (!calculationTracker.endCalculation(token, CalculationOutcome.OK)) {
                                Log.d(NavigationEngine.TAG, "acquire: superseded route result ignored")
                                return@launch
                            }
                            Log.d(NavigationEngine.TAG, "acquire: route calculated, starting navigation")
                            _state.update { it.withFailure(null) }
                            _acquiredRoute.value = route
                            startInternal(route, vehicle, keepRerouteCooldown = fromReroute)
                        }
                    }

                    /**
                     * The routing layer named the cause (spec: `routing-failure-reporting` — A
                     * failed route calculation reports a reason): the kind, the failing end and the
                     * distance to the nearest road the router could use reach the surfaces as one
                     * typed failure.
                     */
                    override fun onErrorDetail(
                        kind: Int,
                        detail: String,
                        nearestRoadDistanceMeters: Double
                    ) {
                        scope.launch(Dispatchers.Main) {
                            val failure = navigationFailureOf(
                                kind = kind,
                                detail = detail,
                                nearestRoadDistanceMeters = nearestRoadDistanceMeters
                            )
                            Log.e(NavigationEngine.TAG, "acquire: route calculation failed: reason=${failure.reason} detail=$detail")
                            if (!calculationTracker.endCalculation(token, CalculationOutcome.ERROR, failure)) {
                                return@launch
                            }
                            if (ownsLease) releaseNavLease()
                            _state.update { it.withoutRerouteAttemptFlag().withFailure(failure) }
                        }
                    }

                    /**
                     * The callback interface's fallback: reached only by a native library that calls
                     * the plain failure callback, so the cause is unknown.
                     */
                    override fun onError(message: String) {
                        onErrorDetail(RouteCallback.KIND_UNKNOWN, message, Double.NaN)
                    }

                    override fun onCancel() {
                        scope.launch(Dispatchers.Main) {
                            // A cancel this engine asked for has already cleared the
                            // state; this path covers a cancellation by a newer native
                            // request. Either way only the live token clears state.
                            calculationTracker.endCalculation(token, CalculationOutcome.CANCELLED)
                        }
                    }
                }
            )
        } catch (e: Throwable) {
            // Confines a native throwable that is not an Exception as well (spec:
            // `navigation-engine` — Native failure is confined, not fatal).
            withContext(Dispatchers.Main) {
                Log.e(NavigationEngine.TAG, "acquire failed", e)
                val failure = NavigationFailure(
                    reason = FailureReason.ENGINE_FAILURE,
                    detail = e.message
                )
                if (!calculationTracker.endCalculation(token, CalculationOutcome.ERROR, failure)) {
                    return@withContext
                }
                if (ownsLease) releaseNavLease()
                _state.update {
                    it.withoutRerouteAttemptFlag().withFailure(failure)
                }
            }
        }
    }
}
/**
 * One coordinate-free line per roundabout manoeuvre, not one per position update: the engine is
 * fed on every fix, and the fields only change when the manoeuvre does (task 7.2). Main-thread only,
 * like the state it reads. The line's shape is asserted in `RoundaboutInstructionDiagnosticsTest`.
 */
internal fun NavigationEngine.logRoundaboutStep(step: RouteStep) {
    if (!logsRoundabout(step)) return
    val line = roundaboutStepLine(step)
    if (line == lastRoundaboutLine) return
    lastRoundaboutLine = line
    DiagnosticsLog.log(NavigationEngine.ROUNDABOUT_TAG, line)
}
/**
 * Start a reroute calculation once the confirmation gate accepts an off-route
 * report. Self-sufficient: the retained destination and the vehicle profile of
 * the running session are used, so no surface participates
 * (spec: `navigation-engine` — Reroute without a surface UI).
 */
internal fun NavigationEngine.confirmReroute(
    lat: Double,
    lon: Double,
    destLat: Double,
    destLon: Double,
    deviationMeters: Double?,
    confirmElapsedMs: Long
) {
    _state.update { it.copy(isRerouting = true, isOffRoute = true) }
    announceOffRouteDeparture()
    val vehicle = _state.value.vehicle ?: Vehicle.CAR
    val retainedDestLat = _state.value.destLat.takeIf { !it.isNaN() } ?: destLat
    val retainedDestLon = _state.value.destLon.takeIf { !it.isNaN() } ?: destLon
    // Coordinate-free latency measurement (spec: `reroute-trigger` — End-to-end latency
    // bound on either surface): the off-route age at confirmation, the confirmation floor
    // that was actually elapsed, and the deviation the fast path saw. `lastOnRouteTime` is
    // 0 for a session that never reported `OnRoute`, so no off-route age is known then.
    DiagnosticsLog.log(
        NavigationEngine.REROUTE_TAG,
        NavigationEngine.rerouteDiagnosticLine(
            offrouteMs = (timeSource.nowMillis() - lastOnRouteTime).takeIf { lastOnRouteTime > 0L },
            confirmMs = confirmElapsedMs,
            deviationM = deviationMeters
        )
    )
    Log.d(NavigationEngine.TAG, "onRerouteRequest: rerouting vehicle=$vehicle")
    calculateAndStart(lat, lon, retainedDestLat, retainedDestLon, vehicle, fromReroute = true)
}
/**
 * Look up road info for the given position estimate.
 *
 * On route with a resolved way, the engine's way IS the route's street — its
 * name/ref/type are used directly, no area search and no throttle (a free state
 * copy per estimate; spec: current-road-info). Off route or without way info, a
 * throttled bearing-aware lookup (`getRoadAt`) runs off the main thread
 * (spec: current-road-info off-route scenario).
 */
internal fun NavigationEngine.updateRoadInfoFromPosition(position: NavigationPosition) {
    val onRoute = position.state == com.framstag.libosmscout.client.NavigationState.OnRoute
    if (onRoute && (position.wayName.isNotEmpty() || position.wayRef.isNotEmpty())) {
        _state.update { it.copy(
            currentRoadInfo = CurrentRoadInfo(position.wayRef, position.wayType, position.wayName)
        ) }
        return
    }

    val now = timeSource.nowMillis()
    if (now - lastRoadInfoTime < NavigationEngine.ROAD_INFO_THROTTLE_MS) return

    // Skip if position hasn't moved significantly (~50m at mid-latitudes)
    if (!lastRoadInfoLat.isNaN() && !lastRoadInfoLon.isNaN()) {
        val dx = position.lat - lastRoadInfoLat
        val dy = position.lon - lastRoadInfoLon
        if (dx * dx + dy * dy < 0.0005 * 0.0005) return
    }

    lastRoadInfoTime = now
    lastRoadInfoLat = position.lat
    lastRoadInfoLon = position.lon

    scope.launch(dispatchers.io) {
        try {
            val road = client.get().getRoadAt(position.lat, position.lon, position.bearing)
            // The lookup stays off the main thread; its result is published through the
            // main dispatcher that owns navigation-state publication, so this background
            // worker cannot publish a snapshot of its own (spec: `navigation-engine` —
            // Engine lifecycle and threading).
            withContext(Dispatchers.Main) {
                _state.update { it.copy(
                    currentRoadInfo = road?.let { info ->
                        CurrentRoadInfo(info.ref, info.typeName, info.name)
                    } ?: null
                ) }
            }
        } catch (e: Throwable) {
            // A road-name lookup is cosmetic: confine it (including a native
            // Error) and keep navigating (spec: `navigation-engine` — Native
            // failure is confined, not fatal).
            Log.e(NavigationEngine.TAG, "Road info lookup failed", e)
        }
    }
}
