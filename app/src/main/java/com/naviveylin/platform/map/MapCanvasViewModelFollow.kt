package com.naviveylin.platform.map

import com.naviveylin.feature.map.diagnosticNumber
import android.util.Log
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.naviveylin.R
import com.naviveylin.core.diagnostics.DiagnosticsLog
import com.naviveylin.core.runtime.FreeDrivingStatusProvider
import com.naviveylin.core.geometry.VehicleAnchorPosition
import com.naviveylin.core.geometry.anchorCenter
import com.naviveylin.core.geometry.resolveAnchorFraction
import com.naviveylin.location.GpsFix
import com.naviveylin.location.LocationConsumers
import com.naviveylin.core.follow.FixFreshness
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin
import kotlin.math.sqrt


/** Follow render center: the displayed position once the display loop runs, else the marker fix. */
internal fun MapCanvasViewModel.followRenderCenterLat(): Double =
    if (!followDisplayLat.isNaN()) followDisplayLat else smoothedCenterLat

internal fun MapCanvasViewModel.followRenderCenterLon(): Double =
    if (!followDisplayLon.isNaN()) followDisplayLon else smoothedCenterLon

/**
 * Resolve the active preset into the visible map area and publish it as
 * [MapCanvasUiState.resolvedAnchor] (single source used by the render target and
 * the marker projection). Called whenever the preset, the canvas size or the
 * overlay insets change.
 */
internal fun MapCanvasViewModel.publishResolvedAnchor(
    anchor: VehicleAnchorPosition = _uiState.value.activeFollowAnchor
) {
    val resolved = resolveAnchorFraction(
        anchor,
        leftPx = overlayInsetLeftPx,
        topPx = overlayInsetTopPx,
        rightPx = overlayInsetRightPx,
        bottomPx = overlayInsetBottomPx,
        screenW = screenWidth,
        screenH = screenHeight
    )
    if (resolved != _uiState.value.resolvedAnchor) {
        _uiState.value = _uiState.value.copy(resolvedAnchor = resolved)
    }
}

/**
 * Anchor-centered render target for [lat]/[lon] under the active follow
 * anchor (spec: smooth-follow — Anchor-centered follow framing): the
 * viewport center that projects the position to the *resolved* anchor screen
 * fraction (visible-area mapped, see [publishResolvedAnchor]) under [angle].
 * The anchor is applied HERE and nowhere else — the follow blit then carries
 * the prediction drift only. Falls back to the raw position while the canvas
 * size is unknown.
 */
internal fun MapCanvasViewModel.followRenderTarget(
    lat: Double, lon: Double, mag: Double, angle: Double
): Pair<Double, Double> {
    if (screenWidth <= 0 || screenHeight <= 0) return lat to lon
    val anchor = _uiState.value.resolvedAnchor
    return anchorCenter(
        lat, lon, anchor.fx, anchor.fy, mag,
        screenWidth, screenHeight, projectionDpi, normalizeAngle(angle)
    )
}

/** Keep the internal suspension flag and its uiState mirror in sync. */
internal fun MapCanvasViewModel.setAutoZoomSuspended(suspended: Boolean) {
    autoZoomSuspended = suspended
    _uiState.value = _uiState.value.copy(driveSuspended = suspended)
}

/** Get the current navigation position for marker rendering. */
fun MapCanvasViewModel.getNavigationPosition(): com.framstag.libosmscout.client.NavigationPosition? = _navPosition

/**
 * Filter speed spikes: reject speed above the plausibility ceiling. An unknown speed stays unknown
 * (NaN) rather than falling back to a remembered value (spec: `auto-speed-zoom` — Auto-zoom speed
 * source per surface): the seed this used to hold pinned the phone's free-driving zoom target to
 * the 20 km/h level, so a free drive at 90+ km/h never zoomed out.
 */
internal fun MapCanvasViewModel.filterSpeed(rawSpeedKmH: Double): Double {
    if (rawSpeedKmH >= 0 && rawSpeedKmH <= MapCanvasViewModel.MAX_PLAUSIBLE_SPEED_KMH) {
        lastValidSpeedKmH = rawSpeedKmH
    }
    return lastValidSpeedKmH
}

/**
 * Push the marker state to the renderer (for the next render job) AND to the
 * overlay state directly. The overlay must show the latest fix immediately —
 * waiting for the next rendered frame would lag the marker behind the vehicle
 * (throttled renders, no render on < 5 m movement). The overlay projects the
 * marker against the displayed frame's viewport, so a fresh fix on a stale map
 * is still anchored correctly.
 */
internal fun MapCanvasViewModel.updateMarkerState(lat: Double, lon: Double, bearing: Double, accuracy: Double) {
    mapRenderer?.setGpsMarkerState(lat, lon, bearing, accuracy)
    _uiState.value = _uiState.value.copy(
        gpsMarkerLat = lat,
        gpsMarkerLon = lon,
        gpsMarkerBearing = bearing,
        gpsMarkerAccuracy = accuracy
    )
}

/** Compute turn zoom boost floor: 16.0 if ≤ 2000m, 15.0 if ≤ 5000m, 0.0 otherwise. */
internal fun MapCanvasViewModel.computeTurnBoost(turnDistanceMeters: Double): Double {
    if (turnDistanceMeters < 0 || turnDistanceMeters.isNaN()) return 0.0
    return when {
        turnDistanceMeters <= 2000.0 -> 16.0
        turnDistanceMeters <= 5000.0 -> 15.0
        else -> 0.0
    }
}

/**
 * Find nearest strong curve in route geometry ahead of current position.
 * Returns distance in meters to the curve, or NaN if none found within lookAhead.
 */
internal fun MapCanvasViewModel.findNearestCurve(lat: Double, lon: Double, lookAheadMeters: Double = 500.0): Double {
    val rLats = routeLats ?: return Double.NaN
    val rLons = routeLons ?: return Double.NaN
    if (rLats.size < 3) return Double.NaN

    // Find closest point on route to current position
    var closestIdx = 0
    var closestDist = Double.MAX_VALUE
    for (i in rLats.indices) {
        val dlat = lat - rLats[i]
        val dlon = lon - rLons[i]
        val dist = dlat * dlat + dlon * dlon
        if (dist < closestDist) {
            closestDist = dist
            closestIdx = i
        }
    }

    // Look ahead for bearing changes > 30 degrees
    var accumulatedDist = 0.0
    for (i in closestIdx until rLats.size - 2) {
        val lat1 = rLats[i]
        val lon1 = rLons[i]
        val lat2 = rLats[i + 1]
        val lon2 = rLons[i + 1]
        val lat3 = rLats[i + 2]
        val lon3 = rLons[i + 2]

        val segDist = haversine(lat1, lon1, lat2, lon2)
        accumulatedDist += segDist
        if (accumulatedDist > lookAheadMeters) break

        val bearing1 = Math.toDegrees(Math.atan2(
            Math.sin(Math.toRadians(lon2 - lon1)) * Math.cos(Math.toRadians(lat2)),
            Math.cos(Math.toRadians(lat1)) * Math.sin(Math.toRadians(lat2)) -
            Math.sin(Math.toRadians(lat1)) * Math.cos(Math.toRadians(lat2)) * Math.cos(Math.toRadians(lon2 - lon1))
        ))

        val bearing2 = Math.toDegrees(Math.atan2(
            Math.sin(Math.toRadians(lon3 - lon2)) * Math.cos(Math.toRadians(lat3)),
            Math.cos(Math.toRadians(lat2)) * Math.sin(Math.toRadians(lat3)) -
            Math.sin(Math.toRadians(lat2)) * Math.cos(Math.toRadians(lat3)) * Math.cos(Math.toRadians(lon3 - lon2))
        ))

        var delta = Math.abs(bearing1 - bearing2)
        if (delta > 180) delta = 360 - delta

        if (delta > 30.0) {
            return accumulatedDist
        }
    }

    return Double.NaN
}

/** Haversine distance between two coordinates in meters. */
internal fun MapCanvasViewModel.haversine(lat1: Double, lon1: Double, lat2: Double, lon2: Double): Double {
    val R = 6371000.0
    val dlat = Math.toRadians(lat2 - lat1)
    val dlon = Math.toRadians(lon2 - lon1)
    val a = Math.sin(dlat / 2) * Math.sin(dlat / 2) +
            Math.cos(Math.toRadians(lat1)) * Math.cos(Math.toRadians(lat2)) *
            Math.sin(dlon / 2) * Math.sin(dlon / 2)
    return R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a))
}

/**
 * Smooth the GPS center. With alpha 1.0 the center follows the raw fix
 * directly so the marker never drifts away from the road/track. For jumps
 * larger than CENTER_SMOOTH_MAX_JUMP_M the new fix is used directly so the
 * map does not lag after a teleport / first fix.
 */
internal fun MapCanvasViewModel.smoothCenter(newLat: Double, newLon: Double): Pair<Double, Double> {
    if (smoothedCenterLat.isNaN()) {
        smoothedCenterLat = newLat
        smoothedCenterLon = newLon
        return Pair(newLat, newLon)
    }
    val dist = distanceMeters(newLat, newLon, smoothedCenterLat, smoothedCenterLon)
    if (dist > centerSmoothMaxJumpM) {
        smoothedCenterLat = newLat
        smoothedCenterLon = newLon
        return Pair(newLat, newLon)
    }
    smoothedCenterLat = smoothedCenterLat * (1.0 - centerSmoothAlpha) + newLat * centerSmoothAlpha
    smoothedCenterLon = smoothedCenterLon * (1.0 - centerSmoothAlpha) + newLon * centerSmoothAlpha
    return Pair(smoothedCenterLat, smoothedCenterLon)
}

/** Compare two angles in radians, tolerating wrap-around and floating-point noise. */
internal fun MapCanvasViewModel.isAngleSame(a: Double, b: Double): Boolean {
    return kotlin.math.abs(normalizeAngle(a - b)) < 1e-4
}

/**
 * Whether turn-by-turn route guidance is currently active — selects the
 * routing vs free-driving vehicle anchor.
 */
internal fun MapCanvasViewModel.isNavigatingNow(): Boolean =
    _navigationViewModel?.state?.value?.isNavigating == true

/**
 * Set the routing vehicle anchor **for the phone** (spec: location-options-ui —
 * vehicle position controls). Persists through the shared settings storage in the
 * PHONE's own field, so a picker change here never alters Android Auto's anchor
 * (that one is configured on the car).
 */
fun MapCanvasViewModel.setRoutingAnchor(anchor: VehicleAnchorPosition) {
    routingAnchor = anchor
    _uiState.value = _uiState.value.copy(
        routingAnchor = anchor,
        activeFollowAnchor = if (isNavigatingNow()) routingAnchor else freeDrivingAnchor
    )
    publishResolvedAnchor()
    viewModelScope.launch {
        settingsController.update { it.copy(routingAnchorId = anchor.id) }
    }
}

/**
 * Set the free-driving vehicle anchor **for the phone** (spec:
 * location-options-ui — vehicle position controls). Persists in the phone's own
 * field; Android Auto keeps its own value.
 */
fun MapCanvasViewModel.setFreeDrivingAnchor(anchor: VehicleAnchorPosition) {
    freeDrivingAnchor = anchor
    _uiState.value = _uiState.value.copy(
        freeDrivingAnchor = anchor,
        activeFollowAnchor = if (isNavigatingNow()) routingAnchor else freeDrivingAnchor
    )
    publishResolvedAnchor()
    viewModelScope.launch {
        settingsController.update { it.copy(freeDrivingAnchorId = anchor.id) }
    }
}

internal fun MapCanvasViewModel.distanceMeters(lat1: Double, lon1: Double, lat2: Double, lon2: Double): Double {
    val earthRadiusM = 6_371_000.0
    val dLat = Math.toRadians(lat2 - lat1)
    val dLon = Math.toRadians(lon2 - lon1)
    val a = (sin(dLat / 2) * sin(dLat / 2) +
        cos(Math.toRadians(lat1)) * cos(Math.toRadians(lat2)) * sin(dLon / 2) * sin(dLon / 2))
        .coerceIn(0.0, 1.0)
    return earthRadiusM * 2 * atan2(sqrt(a), sqrt(1 - a))
}

/**
 * Resolve the max speed of the road at [lat]/[lon] for the follow-mode
 * speed widget (spec: map-speed-widget). Throttled: re-resolves only after
 * significant movement or a cooldown, off the main thread. getMaxSpeedAt
 * returns a negative value when the road has no limit → NaN (unknown).
 */
internal fun MapCanvasViewModel.resolveMaxSpeed(lat: Double, lon: Double) {
    val now = System.currentTimeMillis()
    val moved = lastMaxSpeedLat.isNaN() ||
        distanceMeters(lastMaxSpeedLat, lastMaxSpeedLon, lat, lon) > MapCanvasViewModel.MAX_SPEED_RESOLVE_MOVE_M
    val cooldownElapsed = now - lastMaxSpeedResolveMs >= MapCanvasViewModel.MAX_SPEED_RESOLVE_INTERVAL_MS
    if (!moved && !cooldownElapsed) return
    lastMaxSpeedLat = lat
    lastMaxSpeedLon = lon
    lastMaxSpeedResolveMs = now
    viewModelScope.launch(defaultDispatcher) {
        val maxSpeed = try {
            client.getMaxSpeedAt(lat, lon)
        } catch (e: Exception) {
            Log.w(MapCanvasViewModel.TAG, "getMaxSpeedAt failed", e)
            Double.NaN
        }
        _uiState.value = _uiState.value.copy(
            maxSpeedKmH = maxSpeed.takeIf { it > 0.0 } ?: Double.NaN
        )
    }
}

/**
 * Resolve the road at [lat]/[lon] for the free-driving street label
 * (spec: current-road-info — current road shown when no route is active).
 * Bearing-aware native lookup, throttled like [resolveMaxSpeed]: re-resolves
 * only after significant movement or a cooldown, off the main thread.
 */
internal fun MapCanvasViewModel.resolveCurrentRoad(lat: Double, lon: Double, bearing: Double) {
    val now = System.currentTimeMillis()
    val moved = lastRoadLat.isNaN() ||
        distanceMeters(lastRoadLat, lastRoadLon, lat, lon) > MapCanvasViewModel.ROAD_RESOLVE_MOVE_M
    val cooldownElapsed = now - lastRoadResolveMs >= MapCanvasViewModel.ROAD_RESOLVE_INTERVAL_MS
    if (!moved && !cooldownElapsed) return
    lastRoadLat = lat
    lastRoadLon = lon
    lastRoadResolveMs = now
    viewModelScope.launch(defaultDispatcher) {
        val road = try {
            client.getRoadAt(lat, lon, bearing)
        } catch (e: Exception) {
            Log.w(MapCanvasViewModel.TAG, "getRoadAt failed", e)
            null
        }
        // Publish the resolved road (or its absence) into the shared
        // free-driving status instead of keeping a private copy: the label and
        // the notification read the same value (spec: `current-road-info` —
        // One free-driving road/speed status feeds every surface and the
        // notification).
        freeDrivingRoad = road
        publishFreeDrivingStatus(_uiState.value.currentSpeedKmH)
    }
}

/**
 * Publish the phone surface's road/speed into the shared status (spec:
 * `current-road-info`). The provider itself drops an unchanged value, so this
 * is safe to call at the fix rate.
 */
internal fun MapCanvasViewModel.publishFreeDrivingStatus(speedKmH: Double) {
    freeDrivingStatusProvider.publish(
        FreeDrivingStatusProvider.SURFACE_PHONE,
        freeDrivingRoad,
        speedKmH
    )
}

fun MapCanvasViewModel.onToggleFollowMode(enabled: Boolean) {
    // The session owns the camera while it is open (spec: route-planning-session —
    // Session holds the camera while active): a follow re-engage is refused there,
    // and the re-center affordance re-engages after the session has ended.
    if (enabled && sessionHoldsCamera()) return
    _uiState.value = _uiState.value.copy(followMode = enabled)
    if (enabled) {
        // Reset auto-zoom state for fresh navigation start
        setAutoZoomSuspended(false)
        lastSpeedBandIndex = -1
        currentTargetMag = 15.0
        lastAutoZoomCommitMs = 0L
        turnPassedDistance = Double.NaN
        lastValidSpeedKmH = Double.NaN
        // Set initial magnification to routing-sensible default
        _uiState.value = _uiState.value.copy(
            viewport = _uiState.value.viewport.copy(magnification = MapCanvasViewModel.DRIVE_PRESET_MAG)
        )

        // Immediately center on current GPS position
        val loc = locationService.location.value
        if (loc != null) {
            // Apply orientation: if north-up, reset angle; if follow-direction, use bearing
            val isNavigating = _navigationViewModel?.state?.value?.isNavigating == true
            val isNorthUp = when (mode) {
                MapMode.NAVIGATION, MapMode.FREE_DRIVE -> _uiState.value.navNorthUp
                MapMode.BROWSE -> _uiState.value.freeFormNorthUp
            }
            val angle = if (!isNorthUp && !loc.markerBearing.isNaN()) {
                computeMapAngle(isNorthUp, loc.markerBearing)
            } else 0.0

            // Anchor-centered from the first frame (spec: smooth-follow —
            // Anchor restored after manual pan or re-center).
            val (targetLat, targetLon) = followRenderTarget(
                loc.lat, loc.lon, _uiState.value.viewport.magnification, angle
            )
            _uiState.value = _uiState.value.copy(
                viewport = _uiState.value.viewport.copy(
                    centerLat = targetLat,
                    centerLon = targetLon,
                    angle = angle
                )
            )
            renderMap()
        }
    }
}

/**
 * Disengage follow mode (called on manual pan/zoom/rotate). In FREE_DRIVE
 * this suspends the drive preset (spec: map-modes — drive suspension). In
 * BROWSE it does nothing to the re-center button: that visibility is derived
 * from the viewport and the fix, not from a remembered interaction (spec:
 * map-modes — Browse re-center).
 */
fun MapCanvasViewModel.disengageFollowMode() {
    val s = _uiState.value
    if (s.followMode) {
        // Leave follow mode on the framing the user actually sees: the viewport
        // center becomes the displayed frame's center (the anchor center), so the
        // first pan/zoom continues from the shown frame instead of jumping by the
        // anchor offset (spec: smooth-follow — Anchor restored after manual pan or
        // re-center).
        val shown = s.renderViewport
        _uiState.value = s.copy(
            followMode = false,
            driveSuspended = true,
            viewport = if (shown != null) {
                s.viewport.copy(centerLat = shown.lat, centerLon = shown.lon)
            } else {
                s.viewport
            }
        )
    }
}

/**
 * Enter FREE_DRIVE mode (spec: map-modes — mode toggle): applies the drive
 * preset — follow on, auto-zoom on, heading-up, centered on the current GPS
 * position at the driving zoom. Runtime state only; per-mode sub-options
 * (auto-zoom, orientation) stay user-adjustable in the config sheet.
 */
fun MapCanvasViewModel.enterFreeDrive() {
    if (mode == MapMode.NAVIGATION) return
    val loc = locationService.location.value
    setAutoZoomSuspended(false)
    val angle = if (loc != null && !loc.markerBearing.isNaN()) {
        computeMapAngle(false, loc.markerBearing)
    } else 0.0
    // Anchor-centered framing for the drive preset (spec: smooth-follow —
    // Anchor-centered follow framing).
    val (targetLat, targetLon) = if (loc != null) {
        followRenderTarget(loc.lat, loc.lon, MapCanvasViewModel.DRIVE_PRESET_MAG, angle)
    } else {
        _uiState.value.viewport.centerLat to _uiState.value.viewport.centerLon
    }
    _uiState.value = _uiState.value.copy(
        followMode = true,
        autoZoomEnabled = true,
        navNorthUp = false,
        driveSuspended = false,
        browseReCenterVisible = false,
        viewport = _uiState.value.viewport.copy(
            magnification = MapCanvasViewModel.DRIVE_PRESET_MAG,
            centerLat = targetLat,
            centerLon = targetLon,
            angle = angle
        )
    )
    // Reset auto-zoom state for a fresh drive start
    lastSpeedBandIndex = -1
    currentTargetMag = 15.0
    lastAutoZoomCommitMs = 0L
    turnPassedDistance = Double.NaN
    lastValidSpeedKmH = Double.NaN
    renderMap()
}

/**
 * Apply the BROWSE representation preset (spec: map-modes — mode presets):
 * follow off, north-up orientation, drive suspension and browse-drift flags
 * cleared. The viewport center and zoom are intentionally kept where they
 * are — representation settings only, not a viewport restore.
 */
internal fun MapCanvasViewModel.applyBrowseRepresentation() {
    _uiState.value = _uiState.value.copy(
        followMode = false,
        freeFormNorthUp = true,
        driveSuspended = false,
        browseReCenterVisible = false,
        viewport = _uiState.value.viewport.copy(angle = 0.0)
    )
}

/**
 * Exit FREE_DRIVE to BROWSE (spec: map-modes — mode toggle): follow off,
 * north-up, staying at the current position and zoom.
 */
fun MapCanvasViewModel.exitFreeDrive() {
    if (mode != MapMode.FREE_DRIVE) return
    applyBrowseRepresentation()
    renderMap()
}

/**
 * Reset a suspended FREE_DRIVE to the standard drive values (spec:
 * map-modes — drive suspension and reset): follow on, auto-zoom on,
 * heading-up, speed-based driving zoom.
 */
fun MapCanvasViewModel.resetDrivePreset() {
    if (mode != MapMode.FREE_DRIVE) return
    val loc = locationService.location.value
    setAutoZoomSuspended(false)
    val angle = if (loc != null && !loc.markerBearing.isNaN()) {
        computeMapAngle(false, loc.markerBearing)
    } else 0.0
    // Re-engage on the anchor-centered frame (spec: smooth-follow — Anchor
    // restored after manual pan or re-center).
    val (targetLat, targetLon) = if (loc != null) {
        followRenderTarget(loc.lat, loc.lon, _uiState.value.viewport.magnification, angle)
    } else {
        _uiState.value.viewport.centerLat to _uiState.value.viewport.centerLon
    }
    _uiState.value = _uiState.value.copy(
        followMode = true,
        autoZoomEnabled = true,
        navNorthUp = false,
        driveSuspended = false,
        viewport = _uiState.value.viewport.copy(
            centerLat = targetLat,
            centerLon = targetLon,
            angle = angle
        )
    )
    lastSpeedBandIndex = -1
    currentTargetMag = 15.0
    lastAutoZoomCommitMs = 0L
    turnPassedDistance = Double.NaN
    lastValidSpeedKmH = Double.NaN
    renderMap()
}

/**
 * Derive the quality of [loc] (spec: `gps-fix-quality` — Fix availability and quality tiers):
 * NONE without a fix, for a fix past [fixAgeLimitMs] and while the platform reports the location
 * source disabled; POOR/GOOD by the reported accuracy otherwise. One definition for both callers —
 * the fix-driven pipeline and the re-evaluation tick that decides whether a tick is needed.
 *
 * The source read is a system-server binder call, so it runs on [defaultDispatcher]: the tick
 * caller is already off the main thread (no hop), the pipeline caller is the main-confined
 * collector.
 */
internal suspend fun MapCanvasViewModel.deriveFixQuality(loc: GpsFix?): GpsFixQuality = when {
    loc == null -> GpsFixQuality.NONE
    FixFreshness.isAgedOut(loc.time, timeSource.nowMillis(), fixAgeLimitMs) -> GpsFixQuality.NONE
    !withContext(defaultDispatcher) { locationService.isLocationSourceEnabled() } ->
        GpsFixQuality.NONE
    loc.accuracy > MapCanvasViewModel.GPS_FIX_MAX_ACCURACY_M -> GpsFixQuality.POOR
    else -> GpsFixQuality.GOOD
}

/**
 * Re-derive the BROWSE re-center visibility from the current viewport, canvas
 * and fix (spec: map-modes — Browse re-center). The offset is measured on
 * every UI-state change, so panning, zooming and vehicle movement all count
 * and nothing has to be remembered. Appear edge: beyond
 * [RECENTER_SHOW_OFFSET_PX] continuously for [RECENTER_DWELL_MS]; hide edge:
 * below [RECENTER_HIDE_OFFSET_PX], immediately; between the two the current
 * visibility is held, so a shown button cannot be toggled off by hovering at
 * the appear threshold. There is no suspension point between the read and the
 * write, so the copy cannot clobber a concurrent update.
 */
internal fun MapCanvasViewModel.refreshBrowseReCenter(state: MapCanvasUiState) {
    var offsetPx = Double.NaN
    val visible = if (mode != MapMode.BROWSE || state.gpsFixQuality == GpsFixQuality.NONE) {
        browseReCenterBeyondSinceMs = 0L
        false
    } else {
        offsetPx = MapCanvasViewModel.browseCenterOffsetPx(
            state.viewport.centerLat, state.viewport.centerLon,
            state.viewport.magnification, state.viewport.angle,
            state.canvasWidthPx, state.canvasHeightPx, projectionDpi,
            state.gpsMarkerLat, state.gpsMarkerLon
        )
        when {
            offsetPx.isNaN() -> {
                browseReCenterBeyondSinceMs = 0L
                false
            }
            offsetPx < MapCanvasViewModel.RECENTER_HIDE_OFFSET_PX -> {
                browseReCenterBeyondSinceMs = 0L
                false
            }
            state.browseReCenterVisible -> {
                // Already visible: nothing is being waited for, so clear the arm and let the
                // re-evaluation ticker go quiet (design D1/D2).
                browseReCenterBeyondSinceMs = 0L
                true
            }
            offsetPx >= MapCanvasViewModel.RECENTER_SHOW_OFFSET_PX -> {
                val now = timeSource.nowMillis()
                if (browseReCenterBeyondSinceMs == 0L) browseReCenterBeyondSinceMs = now
                now - browseReCenterBeyondSinceMs >= MapCanvasViewModel.RECENTER_DWELL_MS
            }
            else -> {
                // Inside the hysteresis band and not shown yet: no dwell
                // accrues, so position noise that keeps dipping below the
                // appear threshold never reveals the button.
                browseReCenterBeyondSinceMs = 0L
                false
            }
        }
    }
    if (state.browseReCenterVisible != visible) {
        _uiState.value = state.copy(browseReCenterVisible = visible)
        logBrowseReCenter(offsetPx, visible)
    }
}

/**
 * Evidence for the derived re-center rule — no screenshot shows why the
 * button appeared. [com.naviveylin.core.diagnostics.DiagnosticsLog.log] only buffers, so
 * this never touches the file on the caller's thread.
 */
internal fun MapCanvasViewModel.logBrowseReCenter(offsetPx: Double, visible: Boolean) {
    val offset = if (offsetPx.isNaN()) "-" else diagnosticNumber("%.1f", offsetPx)
    Log.d(MapCanvasViewModel.TAG, "browse re-center off=" + offset + "px vis=" + visible)
    com.naviveylin.core.diagnostics.DiagnosticsLog.log(
        "RECENTER",
        "off=" + offset + "px vis=" + visible +
            " mag=" + diagnosticNumber("%.2f", _uiState.value.viewport.magnification)
    )
}

/**
 * Re-center in BROWSE (spec: map-modes — Browse re-center): put the current
 * GPS position at the center of the map, stay in BROWSE, hide the button.
 * Deliberately not anchor-framed: the vehicle anchor presets configure the
 * driving modes, and an off-center target would immediately re-show the
 * button the user just dismissed.
 */
fun MapCanvasViewModel.recenterInBrowse() {
    if (mode != MapMode.BROWSE) return
    val loc = locationService.location.value
    if (loc != null) {
        val vp = _uiState.value.viewport
        _uiState.value = _uiState.value.copy(
            browseReCenterVisible = false,
            viewport = vp.copy(centerLat = loc.lat, centerLon = loc.lon)
        )
        renderMap()
    }
}

/**
 * Re-anchor the follow framing on a displayed (predicted) position and render
 * (spec: smooth-follow — Anchor-centered follow framing, Prediction state
 * update). The follow display loop calls this when the blit offset has reached
 * the overrun margin, so the frame is re-rendered with the display position
 * back inside the margin — still anchor-centered, so the vehicle does not jump
 * to the screen center.
 *
 * Single follow center (delta fix-follow-vehicle-jumps): this and the per-fix
 * zoom/rotation renders are the ONLY follow re-renders, and both anchor on
 * [MapCanvasViewModel.followDisplayLat/Lon] — a fix never re-commits the
 * follow center on its own.
 */
fun MapCanvasViewModel.renderFollowFrameAt(lat: Double, lon: Double) {
    if (!_uiState.value.followMode || sessionHoldsCamera()) return
    if (lat.isNaN() || lon.isNaN()) return
    val vp = _uiState.value.viewport
    val (targetLat, targetLon) = followRenderTarget(lat, lon, vp.magnification, vp.angle)
    _uiState.value = _uiState.value.copy(
        viewport = vp.copy(centerLat = targetLat, centerLon = targetLon)
    )
    renderMap()
}

/** Set free-form orientation: true = north-up, false = follow direction. */
fun MapCanvasViewModel.onSetFreeFormOrientation(northUp: Boolean) {
    applyFreeFormOrientation(northUp)
    persistOrientationAndAutoZoom()
}

/**
 * Applies the free-form orientation to the running map, and writes nothing.
 *
 * The settings surface's Karte topic carries this value as a row and writes the stored document
 * itself, so a change made there reaches the map through [applySurfaceWrite] — which calls this
 * half only. Calling the setter instead would have the two writers chase each other: the write emits,
 * the seam applies, the setter writes again, forever (spec: `compass-settings` — Per-mode orientation
 * setting; tasks.md 3.3).
 */
internal fun MapCanvasViewModel.applyFreeFormOrientation(northUp: Boolean) {
    freeFormNorthUpSetByUser = true
    _uiState.value = _uiState.value.copy(freeFormNorthUp = northUp)
    // Apply immediately: if north-up, reset angle; if follow-direction, use current bearing
    if (northUp) {
        _uiState.value = _uiState.value.copy(
            viewport = _uiState.value.viewport.copy(angle = 0.0)
        )
        renderMap()
    } else {
        val loc = locationService.location.value
        if (loc != null && !loc.markerBearing.isNaN()) {
            _uiState.value = _uiState.value.copy(
                viewport = _uiState.value.viewport.copy(
                    angle = -Math.toRadians(loc.markerBearing)
                )
            )
            renderMap()
        }
    }
}

/** Set navigation orientation: true = north-up, false = follow direction. */
fun MapCanvasViewModel.onSetNavOrientation(northUp: Boolean) {
    applyNavOrientation(northUp)
    persistOrientationAndAutoZoom()
}

/**
 * Applies the navigation orientation to the running map, and writes nothing; see
 * [applyFreeFormOrientation] for why the two halves are separate.
 */
internal fun MapCanvasViewModel.applyNavOrientation(northUp: Boolean) {
    navNorthUpSetByUser = true
    _uiState.value = _uiState.value.copy(navNorthUp = northUp)
    // Apply immediately
    if (northUp) {
        _uiState.value = _uiState.value.copy(
            viewport = _uiState.value.viewport.copy(angle = 0.0)
        )
        renderMap()
    } else {
        val navPos = _navPosition
        if (navPos != null && !navPos.bearing.isNaN()) {
            _uiState.value = _uiState.value.copy(
                viewport = _uiState.value.viewport.copy(
                    angle = -Math.toRadians(navPos.bearing)
                )
            )
            renderMap()
        }
    }
}

/**
 * Writes the three values the quick sheet, the compass long press and the settings surface's Karte
 * topic share, as one write.
 *
 * The values are read from the state while the write runs, not captured when the caller asked for it.
 * The stored document is published only once a write has landed, so a queued write carrying the value
 * the caller passed would publish a superseded choice *after* the newest one — and [followSurfaceWrites]
 * would then apply the user's earlier choice over their later one. Reading the state inside the
 * transform makes every queued write store the newest choice instead (spec: `compass-settings` — A user
 * orientation choice outranks an in-flight settings read).
 */
internal fun MapCanvasViewModel.persistOrientationAndAutoZoom() {
    viewModelScope.launch {
        settingsController.update { current ->
            val state = _uiState.value
            current.copy(
                freeFormNorthUp = state.freeFormNorthUp,
                navNorthUp = state.navNorthUp,
                autoZoomEnabled = state.autoZoomEnabled
            )
        }
    }
}

/** Get current location for overlay rendering. */
fun MapCanvasViewModel.getCurrentLocation(): GpsFix? = locationService.location.value

/**
 * Lease GPS updates for the visible phone map (spec: `location-updates-lease`).
 * Idempotent, so the lifecycle callers (screen init, resume) can call it
 * freely; the matching [stopLocationUpdates] releases this surface's lease
 * without touching a lease held by navigation or by the car session.
 */
fun MapCanvasViewModel.startLocationUpdates() {
    if (mapLease == null) {
        mapLease = locationService.acquire(LocationConsumers.PHONE_MAP)
    }
}

/** Release the visible-phone-map GPS lease. */
fun MapCanvasViewModel.stopLocationUpdates() {
    mapLease?.release()
    mapLease = null
}

/** Check if location permission is granted. */
fun MapCanvasViewModel.hasLocationPermission(): Boolean = locationService.hasPermission
