package com.naviveylin.auto.navigation.host

import android.util.Log
import androidx.car.app.Screen
import com.naviveylin.core.port.AutoPosition
import com.naviveylin.core.port.DrivingModeProvider
import kotlin.math.roundToInt
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import com.naviveylin.auto.host.guardedHostCall
import com.naviveylin.auto.render.resolveCommittedAngle
import com.naviveylin.auto.render.shouldCommitViewport
import com.naviveylin.auto.R
import com.naviveylin.auto.surface.StreetNameUpdater
import com.naviveylin.auto.navigation.FreeDrivingScreen

/**
 * Apply a GPS fix: marker, heading-up rotation, auto-zoom, street name.
 * GPX replay tracks usually lack a GPS bearing — fall back to the
 * movement direction between fixes so heading-up still engages.
 */
internal fun FreeDrivingScreen.applyFix(pos: AutoPosition) {
    val nowMs = System.currentTimeMillis()
    lastFixTimeMs = nowMs
    val (speed, bearing) = fixDerivation.derive(pos, nowMs)
    Log.d(
        FreeDrivingScreen.TAG,
        "GPS fix bearing=${pos.bearing} " +
            "effBearing=$bearing speedKmH=${pos.speedKmH} effSpeed=$speed acc=${pos.accuracy}"
    )
    currentSpeedKmH = speed
    rendererGate.setGpsMarker(
        pos.lat, pos.lon, bearing, pos.accuracy,
        speedKmH = speed,
        timeMs = nowMs
    )

    // Heading-up always (spec: "Heading-up orientation"), independent of
    // the shared navNorthUp setting.
    val rawAngle = FreeDrivingScreen.headingAngleRadians(bearing)
    if (rawAngle != null) {
        headingRadians = rawAngle
    }
    // Speed-driven auto-zoom (shared setting; speed → magnification).
    // The feed is gated on !panning (design D2) so the controller state
    // stays frozen during a pan; the commit is gated on !panning too
    // (design D1) so a band-crossing zoom can never re-engage follow
    // mid-pan.
    val newZoom = FreeDrivingScreen.autoZoomTarget(panHandler.panning, autoZoomEnabled, speed, autoZoomController)

    // Heading commit deadband (design D2): the rotation is re-committed only
    // when the smoothed heading moved beyond the deadband from the COMMITTED
    // rotation — below it the fix commits a centre-only change served by the
    // overrun blit instead of a full native render (~1 forced render per fix
    // for a ~0.9°/s signal before the change; spec: auto-smooth-follow —
    // Heading commit deadband / Re-anchor below the heading deadband is
    // served by a blit).
    val committedAngle = rendererGate.rendererOrNull()?.viewportState?.value?.angle
    val commitAngle = resolveCommittedAngle(panHandler.panning, rawAngle, committedAngle)

    if (shouldCommitViewport(panHandler.panning, commitAngle, committedAngle, newZoom)) {
        val commitRenderer = rendererGate.rendererOrNull() ?: return
        // setViewport disengages follow mode, so re-engage + re-center
        // right after (same pattern as NavigationScreen). While panned the
        // commit is gated off — heading-up is always computed here, so
        // without the gate every fix would re-engage follow and yank the
        // map back (spec: auto/map-pan — follow suspended while panned).
        val vp = commitRenderer.viewportState.value
        // Keep the CURRENT FRACTIONAL magnification when the controller has no new
        // target (spec: auto-speed-zoom — Fractional target is committed, not
        // rounded; change `aa-follow-framing-and-zoom-parity`). `vp.zoom` is the
        // integer model level only: using it here rounded the committed
        // magnification to the whole level on every fix without a zoom target, so
        // the display oscillated between (e.g.) 13.08 and 13.00 once per fix —
        // the map breathing in and out radially about the anchor.
        val zoom = newZoom ?: vp.zoomFraction
        // The integer slot keeps the viewport model level; the 5th arg is
        // the fractional render magnification (spec: auto-speed-zoom —
        // Smooth zoom transitions delta — same shape as pinch zoomStep).
        // `commitAngle ?: vp.angle` keeps the committed rotation when the
        // fix's heading change is below the deadband.
        rendererGate.setViewport(vp.lat, vp.lon, zoom.roundToInt(), commitAngle ?: vp.angle, zoom, walkZoom = newZoom != null)
        // Re-engage follow WITHOUT snapping: the extrapolation loop eases
        // the display to the fix (smooth correction, spec:
        // auto-smooth-follow). reCenter() would snap the map back per fix.
        rendererGate.reengageFollow()
        if (newZoom != null) {
            Log.d(FreeDrivingScreen.TAG, "autoZoom commit speed=${pos.speedKmH} mag=$newZoom")
        }
    }

    resolveStreet(pos)
}

/**
 * Throttled bearing-aware road lookup (design D4): native call off the
 * main thread; on success update/clear the label and the limit sign and
 * mark the position as resolved — on failure keep the last values. One
 * `getRoadAt` call feeds both the street label (name + ref) and the
 * speed-limit sign, so they always describe the same road (spec:
 * auto/free-driving, road-lookup-bearing).
 */
internal fun FreeDrivingScreen.resolveStreet(pos: AutoPosition) {
    if (!streetNameUpdater.shouldGeocode(pos.lat, pos.lon)) return
    if (streetJob?.isActive == true) return
    streetJob = scope.launch {
        var failed = false
        val road = withContext(Dispatchers.Default) {
            try {
                entryPoint.autoClientProvider().client().getRoadAt(pos.lat, pos.lon, pos.bearing)
            } catch (e: Exception) {
                Log.w(FreeDrivingScreen.TAG, "road info lookup failed", e)
                failed = true
                null
            }
        }
        // A failed lookup keeps the last values (design D4): it is not the
        // "no road at this position" answer and must not blank the label or
        // publish an empty status.
        if (failed) return@launch
        if (road != null) {
            streetName = StreetNameUpdater.roadDisplayText(road.ref, road.name)
            // getRoadAt returns NaN when the road has no limit — hide the
            // sign (spec: "No sign without a limit").
            maxSpeedKmH = road.maxSpeedKmH.takeIf { !it.isNaN() } ?: Double.NaN
            streetNameUpdater.markGeocoded(pos.lat, pos.lon)
            rendererGate.requestRender()
        }
        // Publish the car's own resolution into the shared free-driving status
        // (spec: `current-road-info` — Car publishes its own resolution into the
        // same status): the same road/speed the car label shows is what the
        // ongoing notification renders. A null road is a real publish
        // ("no road here") — the label disappears, the notification keeps the
        // fallback text.
        FreeDrivingScreen.publishCarRoadStatus(freeDrivingStatusProvider, road, currentSpeedKmH)
    }
}

internal fun FreeDrivingScreen.leaveFreeDriving() {
    Log.d(FreeDrivingScreen.TAG, "Exit free driving")
    drivingModeProvider.setFreeDriving(DrivingModeProvider.SURFACE_AUTO, false)
    // Leaving the mode drops the car's published status, so no road from an
    // ended session survives into the notification (spec: `current-road-info`
    // — Status is empty before the first fix).
    FreeDrivingScreen.clearCarRoadStatus(freeDrivingStatusProvider)
    guardedHostCall("pop (exit free driving)") { screenManager.pop() }
}
