package com.naviveylin.auto.navigation.host

import android.util.Log
import android.view.Surface
import androidx.car.app.Screen
import androidx.car.app.model.CarText
import androidx.car.app.model.Distance
import androidx.car.app.navigation.model.NavigationTemplate
import androidx.car.app.navigation.model.TravelEstimate
import androidx.car.app.model.Template
import com.naviveylin.core.guidance.NavigationState
import com.naviveylin.core.port.AutoSettings
import kotlin.math.roundToInt
import com.naviveylin.core.port.AutoPosition
import com.naviveylin.core.diagnostics.DiagnosticsLog
import com.naviveylin.core.geometry.VehicleAnchorPosition
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import com.naviveylin.auto.host.guardedHostCall
import com.naviveylin.auto.host.CAR_HOST_DIAG_TAG
import com.naviveylin.auto.render.AutoMapRenderer
import com.naviveylin.auto.render.resolveCommittedAngle
import com.naviveylin.auto.render.shouldCommitViewport
import com.naviveylin.auto.map.CalculationStrip
import com.naviveylin.auto.map.displayedCalculationPercent
import com.naviveylin.auto.map.isHostPaneOnRight
import com.naviveylin.auto.R
import com.naviveylin.auto.surface.StreetNameUpdater
import com.naviveylin.auto.navigation.NavigationScreen
import com.naviveylin.auto.navigation.NavigationTemplateMapper
import com.naviveylin.auto.navigation.FreeDrivingScreen
import com.naviveylin.auto.navigation.calculationFailureShownOnSurface

/**
 * Publish the calculation strip's state and wording for [state] (spec:
 * `route-calculation-feedback` — A route calculation during navigation is drawn on the map
 * surface). A change of the *displayed* percentage or of the phase costs a render frame, never a
 * template `invalidate()`: progress is not a host concern any more.
 */
internal fun NavigationScreen.publishCalculationStrip(state: NavigationState) {
    val snapshot = when {
        !state.isNavigating -> CalculationStrip.Snapshot()
        state.calculation != null -> CalculationStrip.Snapshot(
            phase = CalculationStrip.Phase.WAITING,
            percent = state.calculation?.percent
        )
        calculationFailureShownOnSurface(isNavigating = true, reason = state.failure?.reason) ->
            CalculationStrip.Snapshot(phase = CalculationStrip.Phase.FAILED)
        else -> CalculationStrip.Snapshot()
    }
    val label = CalculationStrip.label(
        snapshot = snapshot,
        wait = carContext.getString(R.string.route_calculation_strip_wait),
        waitPercent = carContext.getString(R.string.route_calculation_strip_percent),
        failed = carContext.getString(R.string.route_calculation_strip_failed)
    )
    if (label != calculationStripLabel) {
        calculationStrip = snapshot
        calculationStripLabel = label
        DiagnosticsLog.log(
            CAR_HOST_DIAG_TAG,
            when (snapshot.phase) {
                CalculationStrip.Phase.IDLE -> "strip hidden"
                CalculationStrip.Phase.FAILED -> "strip failed"
                CalculationStrip.Phase.WAITING ->
                    "strip pct=${displayedCalculationPercent(snapshot.percent)} shown=1"
            }
        )
        // Redraw the surface now instead of waiting for the next GPS tick.
        rendererGate.requestRender()
    }
}

/** (spec: auto/navigation-view — template rebuilds,
 * route polyline, destination marker; auto/screen-observation — observed only while
 * the screen is started). Never runs while the screen is stopped, so a stopped
 * screen requests neither a template refresh nor a render.
 */
internal fun NavigationScreen.onNavigationState(state: NavigationState) {
    val changed = hasStateChanged(state)
    lastState = state
    publishCalculationStrip(state)
    // Navigation ended while this screen is visible: leave
    // immediately (design D2). The not-navigating fallback is
    // a dead end — the lone strip BACK would stop nothing — so
    // the screen exits itself instead of relying on the
    // session observer, which may not be collecting yet (e.g.
    // navigation ended during the warmup window). popToRoot is
    // idempotent: the session pops too, and whichever runs
    // first wins, the other is a no-op.
    if (!state.isNavigating) {
        guardedHostCall("popToRoot (navigation ended)") { screenManager.popToRoot() }
        return
    }
    // Route polyline for the map renderer ("_route" style);
    // re-renders when a new route (navigation start/reroute)
    // arrives and clears when navigation stops.
    if (state.routeLats !== lastRouteLats) {
        lastRouteLats = state.routeLats
        rendererGate.setRoute(state.routeLats, state.routeLons)
    }
    // Destination marker follows the navigation context
    // (spec: auto-destination-details); NaN clears it.
    rendererGate.setDestinationMarker(state.destLat, state.destLon, state.destinationName)
    // Current street from the route's way (spec:
    // auto/navigation-view — street from the route, not an
    // area search): updates when the road changes. The
    // ETA-card trip text carries it always (design D1) — a
    // name change needs a template rebuild. The GPS-driven
    // fallback (resolveStreetName) only runs when no road
    // info is in state (off-route).
    val roadText = NavigationScreen.streetNameFromState(state)
    if (NavigationScreen.needsEtaCardRebuild(roadText != null && roadText != streetName)) {
        streetName = roadText
        rendererGate.requestRender()
        invalidate()
    }
    if (changed) {
        invalidate()
        // Redraw the surface hints without waiting for a GPS tick.
        rendererGate.requestRender()
        // Live settings: lane hints + orientation + auto-zoom
        // apply without a screen restart (throttled by state changes);
        // each reload re-applies and only acts on change (see
        // [applyLiveSettings]).
        reloadLiveSettings()
    }
}

/**
 * One GPS fix on the navigation view (spec: auto-smooth-follow — "Fix feed from
 * follow-mode screens"; auto/screen-observation — observed only while the screen is
 * started).
 */
internal fun NavigationScreen.onGpsFix(pos: AutoPosition) {
    // Effective speed/bearing: GPS when valid, else derived
    // from movement (spec: auto-smooth-follow — "Fix feed from
    // follow-mode screens"). The speed opens the renderer's
    // extrapolation gate so the map glides between 1 Hz fixes
    // instead of snapping (spec: auto/navigation-view —
    // "Smooth follow-mode scrolling during navigation").
    val nowMs = System.currentTimeMillis()
    val fix = NavigationScreen.effectiveFixArgs(pos, nowMs, fixDerivation)
    rendererGate.setGpsMarker(
        fix.lat, fix.lon, fix.bearing, fix.accuracy,
        speedKmH = fix.speedKmH,
        timeMs = fix.timeMs
    )
    // Speed-driven auto-zoom (shared setting) + heading-up
    // rotation: one viewport commit per fix. The zoom feed is
    // gated on !panning (design D2) so the controller state
    // stays frozen during a pan; the commit is gated on
    // !panning too (design D1) so a band-crossing zoom can
    // never re-engage follow mid-pan.
    val commitRenderer = rendererGate.rendererOrNull()
    if (commitRenderer != null) {
        val zoom = FreeDrivingScreen.autoZoomTarget(panHandler.panning, autoZoomEnabled, fix.speedKmH, autoZoomController)
        lastSpeedKmH = fix.speedKmH
        val vp = commitRenderer.viewportState.value
        val rawAngle = if (NavigationScreen.shouldRotateHeadingUp(panHandler.panning, navNorthUp, fix.bearing)) {
            -Math.toRadians(fix.bearing)
        } else {
            null
        }
        // Heading commit deadband (design D2): the rotation is
        // re-committed only when the smoothed heading moved beyond
        // the deadband from the COMMITTED rotation — below it the
        // fix commits a centre-only change served by the overrun
        // blit instead of a full native render (spec:
        // auto-smooth-follow — Heading commit deadband / Re-anchor
        // below the heading deadband is served by a blit).
        val commitAngle = resolveCommittedAngle(panHandler.panning, rawAngle, vp.angle)
        if (shouldCommitViewport(panHandler.panning, commitAngle, vp.angle, zoom)) {
            // Keep the CURRENT FRACTIONAL magnification when the
            // controller has no new target (spec: auto-speed-zoom —
            // Fractional target is committed, not rounded; change
            // `aa-follow-framing-and-zoom-parity`): `vp.zoom` is the
            // integer model level only, so using it rounded the
            // committed magnification to the whole level on every fix
            // without a zoom target and the display oscillated between
            // the fractional and the rounded value.
            val newZoom = zoom ?: vp.zoomFraction
            // The integer slot keeps the viewport model level; the
            // 5th arg is the fractional render magnification
            // (spec: auto-speed-zoom — Smooth zoom transitions
            // delta — same shape as pinch zoomStep).
            // `commitAngle ?: vp.angle` keeps the committed rotation
            // when the fix's heading change is below the deadband.
            // `walkZoom` marks the auto-zoom commits: a step larger than
            // the blit window is walked across rendered frames instead of
            // landing in one frame (spec: auto-speed-zoom — Auto-zoom
            // entry transition; design D1/D2).
            rendererGate.setViewport(
                vp.lat, vp.lon, newZoom.roundToInt(), commitAngle ?: vp.angle, newZoom,
                walkZoom = zoom != null
            )
            // Re-engage follow WITHOUT snapping (smooth correction
            // via the extrapolation loop, spec: auto-smooth-follow).
            rendererGate.reengageFollow()
            if (zoom != null) {
                Log.d(NavigationScreen.TAG, "nav autoZoom commit speed=${pos.speedKmH} mag=$zoom")
            }
        }
    }
    resolveStreetName(pos)
}

/**
 * Throttled street-name fallback for off-route / no-road-info states
 * (spec: auto/navigation-view — street from the route while on route, so
 * the GPS-driven lookup only runs when the route way is unavailable).
 * Bearing-aware native lookup off the main thread; failures keep the last
 * label, unnamed roads clear it (design D4, same as free driving).
 */
internal fun NavigationScreen.resolveStreetName(pos: AutoPosition) {
    // On route, the street comes from the route's way via state — the
    // GPS-driven fallback must not fight it.
    if (lastState?.currentRoadInfo != null) return
    if (!streetNameUpdater.shouldGeocode(pos.lat, pos.lon)) return
    if (streetJob?.isActive == true) return
    streetJob = scope.launch {
        val road = withContext(Dispatchers.Default) {
            try {
                entryPoint.autoClientProvider().client().getRoadAt(pos.lat, pos.lon, pos.bearing)
            } catch (e: Exception) {
                Log.w(NavigationScreen.TAG, "street name lookup failed", e)
                null
            }
        }
        if (road != null) {
            streetNameUpdater.markGeocoded(pos.lat, pos.lon)
        }
        val name = road?.let { StreetNameUpdater.roadDisplayText(it.ref, it.name) }
        val changed = name != streetName
        streetName = name
        rendererGate.requestRender()
        // The ETA-card trip text carries the street name always (design
        // D1) — a name change needs a template rebuild.
        if (NavigationScreen.needsEtaCardRebuild(changed)) {
            invalidate()
        }
    }
}

/**
 * Apply the shared settings the navigation surface consumes live — lane
 * hints, orientation, auto-zoom, overspeed and the routing anchor. The
 * anchor re-frames follow mode when it changes; unchanged values are
 * no-ops (spec: auto/navigation-view — "Routing anchor applies when the
 * setting changes during navigation").
 */
internal fun NavigationScreen.applyLiveSettings(settings: AutoSettings) {
    rendererGate.setRouteColours(
        com.naviveylin.core.palette.RouteColour.argbOrNone(settings.routeColourDay),
        com.naviveylin.core.palette.RouteColour.argbOrNone(settings.routeColourNight)
    )
    if (NavigationScreen.settingsDiffer(
            settings,
            laneHintsEnabled,
            navNorthUp,
            autoZoomEnabled,
            overspeedWarningDeltaKmh,
            routingAnchor
        )
    ) {
        val wasAutoZoomEnabled = autoZoomEnabled
        laneHintsEnabled = settings.laneHintsEnabled
        navNorthUp = settings.navNorthUp
        autoZoomEnabled = settings.autoZoomEnabled
        overspeedWarningDeltaKmh = settings.overspeedWarningDeltaKmh
        routingAnchor = VehicleAnchorPosition.fromId(settings.routingAnchorId)
        rendererGate.setFollowAnchor(routingAnchor)
        // The host's panel edge (left in LTR, right in RTL): the
        // anchor resolves against the visible surface area.
        rendererGate.setHostPaneRtl(isHostPaneOnRight(carContext))
        rendererGate.requestRender()
        // Re-enabling auto-zoom applies the target NOW, from the last known speed,
        // instead of waiting for the next fix (spec: auto-speed-zoom — Auto-zoom
        // re-enabled after a manual zoom; design D5).
        if (!wasAutoZoomEnabled && autoZoomEnabled) {
            applyAutoZoomOnReEnable(lastSpeedKmH)
        }
    }
}

/**
 * Re-enable path (spec: auto-speed-zoom — Auto-zoom re-enabled after a manual zoom;
 * design D5): resolve the target from the shared rule ONCE and commit it
 * transition-eligible. The rule itself lives in `FreeDrivingScreen` so the two car
 * screens cannot drift.
 */
internal fun NavigationScreen.applyAutoZoomOnReEnable(speedKmH: Double) {
    val newZoom = FreeDrivingScreen.autoZoomOnReEnable(
        wasEnabled = false,
        enabled = true,
        speedKmH = speedKmH,
        panning = panHandler.panning,
        controller = autoZoomController
    ) ?: return
    FreeDrivingScreen.commitAutoZoom(rendererGate, newZoom, "re-enabled speed=$speedKmH")
}

/** (Re)load the shared settings and apply them (init + every resume). */
internal fun NavigationScreen.reloadLiveSettings() {
    scope.launch {
        runCatching { settingsProvider.load() }
            .onSuccess { applyLiveSettings(it) }
            .onFailure { Log.w(NavigationScreen.TAG, "settings reload failed", it) }
    }
}

internal fun NavigationScreen.hasStateChanged(newState: NavigationState): Boolean {
    return NavigationTemplateMapper.hasStateChanged(lastState, newState)
}

internal fun NavigationScreen.buildTravelEstimate(state: NavigationState): TravelEstimate {
    // remainingDistance arrives in meters from the native engine
    // (NavigationListener.onArrivalEstimate); rounded + unit-split for
    // display (km above 1 km), the host renders per the given unit.
    val remainingDistance = NavigationTemplateMapper.distanceForDisplay(state.remainingDistance)
    val remainingTimeSeconds = ((state.etaMillis - System.currentTimeMillis()) / 1000).coerceAtLeast(0L)
    val arrivalDate = java.util.Date(state.etaMillis)
    val zonedDateTime = java.time.ZonedDateTime.ofInstant(
        arrivalDate.toInstant(),
        java.time.ZoneId.systemDefault()
    )

    val builder = TravelEstimate.Builder(remainingDistance, zonedDateTime)
        .setRemainingTimeSeconds(remainingTimeSeconds)
    // Street name ALWAYS in the host ETA card via setTripText (design D1,
    // spec: auto/navigation-view — the host positions the card, so the
    // name is never covered and is never drawn on the map surface). No
    // trip text when no name is available (spec: "No street name when
    // unnamed").
    NavigationScreen.etaCardText(streetName)?.let { builder.setTripText(CarText.create(it)) }
    return builder.build()
}

internal fun NavigationScreen.onZoomIn() {
    val renderer = rendererGate.rendererOrNull() ?: return
    autoZoomController.suspend()
    val vp = renderer.viewportState.value
    val zoom = (vp.zoom + 1).coerceAtMost(AutoMapRenderer.MAX_ZOOM)
    Log.d(NavigationScreen.TAG, "nav zoom+ $zoom")
    rendererGate.setViewport(vp.lat, vp.lon, zoom, vp.angle, zoom.toDouble())
    rendererGate.reCenter()
}

internal fun NavigationScreen.onZoomOut() {
    val renderer = rendererGate.rendererOrNull() ?: return
    autoZoomController.suspend()
    val vp = renderer.viewportState.value
    val zoom = (vp.zoom - 1).coerceAtLeast(AutoMapRenderer.MIN_ZOOM)
    Log.d(NavigationScreen.TAG, "nav zoom- $zoom")
    rendererGate.setViewport(vp.lat, vp.lon, zoom, vp.angle, zoom.toDouble())
    rendererGate.reCenter()
}

