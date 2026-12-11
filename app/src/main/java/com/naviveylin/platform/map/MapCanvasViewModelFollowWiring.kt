package com.naviveylin.platform.map

import com.naviveylin.feature.map.autoZoomSpeedKmH
import com.naviveylin.feature.map.diagnosticNumber
import android.util.Log
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.naviveylin.R
import com.naviveylin.core.port.DrivingModeProvider
import com.naviveylin.core.runtime.FreeDrivingStatusProvider
import com.naviveylin.core.follow.SpeedZoomTable
import com.naviveylin.core.guidance.remainingMeters
import com.naviveylin.location.GpsFix
import com.naviveylin.location.LocationService
import com.naviveylin.core.follow.SpeedStaleness
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.debounce
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.coroutines.FlowPreview
import kotlin.math.cos
import kotlin.math.sin

/**
 * The observers of this ViewModel's own driving-mode vote: the FREE_DRIVE vote published to the shared provider, and the surface's status cleared when free driving ends.
 */
internal fun MapCanvasViewModel.wireDrivingModeVotes() {
    // Publish FREE_DRIVE mode to the shared driving-state provider: the
    // phone surface's vote is `followMode || driveSuspended` (identical to
    // this ViewModel's mode derivation, spec: map-modes). One observer on
    // the source of truth — no per-transition publish sites to miss. The
    // provider is nullable only for Robolectric tests that omit it.
    val drivingModeProvider = drivingModeProvider
    if (drivingModeProvider != null) {
        viewModelScope.launch {
            _uiState.map { it.followMode || it.driveSuspended }
                .distinctUntilChanged()
                .collect { freeDriving ->
                    drivingModeProvider.setFreeDriving(DrivingModeProvider.SURFACE_PHONE, freeDriving)
                }
        }
    }

    // Leaving free driving clears the surface's published status, so no road
    // from an ended mode survives into the notification (spec: `current-road-info`
    // — Status is empty before the first fix). One observer on the mode's own
    // source, like the driving-mode vote above.
    viewModelScope.launch {
        _uiState.map { it.followMode || it.driveSuspended }
            .distinctUntilChanged()
            .collect { freeDriving ->
                if (!freeDriving) {
                    freeDrivingStatusProvider.clear(FreeDrivingStatusProvider.SURFACE_PHONE)
                }
            }
    }

    // Basemap data changes (download/update/delete while the app runs):
}

/**
 * The GPS fix-quality re-evaluation: the tick that derives it without a new fix and the debounced pipeline that publishes it.
 */
internal fun MapCanvasViewModel.wireFixQuality() {
    // Fix-quality re-evaluation tick (spec: gps-fix-quality — Quality is re-evaluated without a
    // new fix). A counter in a StateFlow, not a cold flow: the combined value must appear as soon
    // as the location flow has one, without waiting for a tick.
    //
    // The loop runs on Dispatchers.Default with the REAL clock — the rule the stale-speed ticker
    // below documents (TODO.md §40.C.16): an endless delay loop on the virtual clock of a test
    // scheduler would keep every `advanceUntilIdle` non-idle. It reports a tick **only** when its
    // own derivation differs from the published quality, because the collector below lives on the
    // main dispatcher: a tick per period would read the main dispatcher from a real thread pool
    // every second, and for a ViewModel that outlives its test that is a read against another
    // test's `Dispatchers.setMain`, failing that later test with `Dispatchers.Main is used
    // concurrently with setting it` (spec: gps-fix-quality — Fix-quality re-evaluation stays off
    // the main thread; TODO.md §121). An unchanged quality therefore costs no main-dispatcher
    // traffic at all, while a real change is detected within one tick and published through the
    // one debounced pipeline below. The comparison is against the published value, so ticks that
    // arrive while a change is still inside the debounce repeat it; the pipeline's own
    // `distinctUntilChanged()` drops them.
    viewModelScope.launch(Dispatchers.Default) {
        while (true) {
            delay(fixQualityTickMs)
            val quality = deriveFixQuality(locationService.location.value)
            // The same tick completes a pending BROWSE appear dwell (spec: map-modes — Browse
            // re-center). The dwell is armed by a state emission, but the failing case has no later
            // emission — a stationary vehicle with the location provider silent — so the deadline
            // has to be delivered on the clock instead of waiting for one. The arm is cleared as
            // soon as the button is visible, and no arm means no write at all.
            //
            // The guard reads the tier this tick just derived, not the published one: the published
            // NONE arrives through a 2 s debounce (see the pipeline below), and the arm is only
            // cleared by a state emission, so a fix that becomes unusable right after arming would
            // otherwise let the clock path reveal the button — the case the requirement's
            // "age out" scenario forbids (independent review 2026-10-11, finding P2-1).
            completeDwellTickIfDue(quality)
            // Counted after the dwell evaluation of the same iteration, so a case that awaits N
            // heartbeats knows those N dwell evaluations have also happened.
            fixQualityTickCount.value = fixQualityTickCount.value + 1L
            if (quality != _gpsFixQuality.value) {
                fixQualityTicks.value = fixQualityTicks.value + 1L
            }
        }
    }

    // GPS fix quality: re-derived on a slow tick as well as on every fix. The location source
    // goes silent when there is nothing new to report — location services switched off, or the
    // minimum-distance throttling at standstill — so a value computed only on emission would
    // stay latched at its last tier forever (spec: gps-fix-quality — Quality is re-evaluated
    // without a new fix). Debounced to prevent flicker; a tick that derives the same quality
    // publishes nothing.
    @OptIn(FlowPreview::class)
    viewModelScope.launch {
        combine(locationService.location, fixQualityTicks) { loc, _ -> loc }
            .map { loc -> deriveFixQuality(loc) }
            .distinctUntilChanged()
            .debounce(2000L)
            .collect { quality ->
                if (quality != _gpsFixQuality.value) {
                    Log.d(MapCanvasViewModel.TAG, "GPS fix quality: $quality")
                }
                _gpsFixQuality.value = quality
                _uiState.value = _uiState.value.copy(gpsFixQuality = quality)

                // Eagerly resolve the admin region once a GOOD fix is
                // available while the search panel is open, so the region
                // name appears without requiring a typed query.
                if (quality == GpsFixQuality.GOOD && searchPanelOpen && searchAdminRegionHandle == 0L) {
                    viewModelScope.launch {
                        withContext(defaultDispatcher) { currentSearchAdminRegionHandle() }
                    }
                }
            }
    }
}

/**
 * The stale-speed decay: a silent provider reads zero instead of its last speed.
 */
internal fun MapCanvasViewModel.wireStaleSpeed() {
    // Stale-speed decay (spec: gps-speed-priority — stationary reads zero).
    // The provider goes silent at standstill (min-distance throttling), so
    // the follow-mode speed must decay to 0 once no fresh fix arrives — the
    // location flow still delivers the LAST fix, which the collect below
    // would otherwise keep re-rendering with its pre-stop speed.
    // Runs on Dispatchers.Default with the REAL clock: the state holders
    // must not feed the (virtual) test scheduler with an endless delay
    // loop, and the follow-mode gate keeps tests that never enable follow
    // mode free of stray zero-writes.
    viewModelScope.launch(Dispatchers.Default) {
        while (true) {
            delay(MapCanvasViewModel.SPEED_STALE_TICK_MS)
            if (_uiState.value.followMode &&
                SpeedStaleness.isStale(lastSpeedFixTime, System.currentTimeMillis())
            ) {
                _uiState.value = _uiState.value.copy(currentSpeedKmH = 0.0)
            }
        }
    }
}

/**
 * The BROWSE re-center visibility, re-derived from state instead of hooked per mutation site.
 */
internal fun MapCanvasViewModel.wireBrowseReCenter() {
    // Browse re-center visibility (spec: map-modes — Browse re-center): one
    // collector re-derives it from the viewport, the canvas and the fix, so
    // every pan, zoom and position update is covered without hooking each
    // mutation site. refreshBrowseReCenter emits only on a visibility change,
    // so it does not re-trigger itself forever.
    viewModelScope.launch {
        combine(uiState, recenterDwellTicks) { state, _ -> state }
            .collect { refreshBrowseReCenter(it) }
    }
}

/**
 * Follow mode: keeps the map center and the marker in sync with the GPS fixes.
 */
internal fun MapCanvasViewModel.wireFollowMode() {
    // Follow mode: keep map center and marker in sync.
    viewModelScope.launch {
        var rendered = RenderedFollowCenter(Double.NaN, Double.NaN)
        locationService.location.collect { fix ->
            if (fix == null) {
                onNoFix()
                return@collect
            }
            publishFix(fix)
            if (isDuplicateFix(fix)) return@collect
            rememberFix(fix)
            // Resolve the road's max speed for the follow-mode speed widget (throttled), the current road
            // for the free-driving street label (bearing-aware, throttled; spec: current-road-info), and
            // publish the fresh speed into the shared free-driving status.
            resolveRoadContext(fix)

            // Use navigation position if available (filtered by engine), else raw GPS
            val isNavigating = _navigationViewModel?.state?.value?.isNavigating == true
            // Vehicle anchor: routing while route guidance is active, else the
            // free-driving anchor (spec: smooth-follow — Vehicle position
            // anchor in follow mode).
            syncActiveAnchor(isNavigating)
            val (markerLat, markerLon) = markerPosition(fix, isNavigating)

            if (!rendersFollowTick()) {
                nonFollowTick(markerLat, markerLon, freshestBearing(fix), fix.accuracy)
                return@collect
            }
            rendered = followTick(fix, markerLat, markerLon, isNavigating, rendered)
        }
    }
}

/**
 * The BROWSE appear dwell the fix-quality tick completes: armed by a state emission, and cleared as soon as the
 * button is visible, so a stationary vehicle with a silent provider still gets its deadline on the clock. The
 * guard reads the tier the tick derived, not the published one, which arrives through a debounce.
 */
private fun MapCanvasViewModel.completeDwellTickIfDue(quality: GpsFixQuality) {
    val armedAtMs = browseReCenterBeyondSinceMs
    if (armedAtMs != 0L && quality != GpsFixQuality.NONE &&
        timeSource.nowMillis() - armedAtMs >= MapCanvasViewModel.RECENTER_DWELL_MS
    ) {
        recenterDwellTickCount.value = recenterDwellTickCount.value + 1L
        recenterDwellTicks.value = recenterDwellTicks.value + 1L
    }
}

/**
 * The marker's position: the navigation position while route guidance is active (filtered by the engine), else
 * the raw fix. A component the engine has not filled reads `NaN` and falls back to the fix's own value.
 */
private fun MapCanvasViewModel.markerPosition(fix: GpsFix, isNavigating: Boolean): Pair<Double, Double> {
    val navPos = _navPosition
    val lat = if (isNavigating && navPos != null && !navPos.lat.isNaN()) navPos.lat else fix.lat
    val lon = if (isNavigating && navPos != null && !navPos.lon.isNaN()) navPos.lon else fix.lon
    return lat to lon
}

/**
 * The follow-mode gate: a follow tick renders unless follow mode is off, or the drive is suspended while the
 * vehicle is in free drive.
 */
private fun MapCanvasViewModel.rendersFollowTick(): Boolean =
    _uiState.value.followMode && !(mode == MapMode.FREE_DRIVE && _uiState.value.driveSuspended)

/** The centre the last follow frame was rendered at, so the next fix measures against the real centre. */
private class RenderedFollowCenter(val lat: Double, val lon: Double)

/** What one auto-zoom evaluation decided: the magnification to commit, and whether it moved. */
private class AutoZoomCommit(val mag: Double, val committed: Boolean)

/** A fix stream that reports nothing: the marker is withdrawn and its state cleared. */
private fun MapCanvasViewModel.onNoFix() {
    _uiState.value = _uiState.value.copy(
        gpsLocation = null,
        gpsMarkerLat = Double.NaN,
        gpsMarkerLon = Double.NaN,
        gpsMarkerBearing = Double.NaN,
        gpsMarkerAccuracy = 0.0
    )
    mapRenderer?.clearGpsMarkerState()
    lastMarkerLat = Double.NaN
    lastMarkerLon = Double.NaN
}

/** Publish one GPS fix — its speed, the fix itself — and the throttled diagnostic line. */
private fun MapCanvasViewModel.publishFix(fix: GpsFix) {
    _uiState.value = _uiState.value.copy(
        gpsLocation = fix,
        currentSpeedKmH = fix.speedKmH
    )
    lastSpeedFixTime = fix.time

    if (logCount++ % 30 == 0) {
        Log.d(MapCanvasViewModel.TAG, "GPS fix acc=${diagnosticNumber("%.1f", fix.accuracy)} " +
                "bearing=${if (!fix.markerBearing.isNaN()) diagnosticNumber("%.1f", fix.markerBearing) else "-"} " +
                "speed=${if (!fix.speedKmH.isNaN()) diagnosticNumber("%.1f", fix.speedKmH) else "-"} " +
                "follow=${_uiState.value.followMode}")
    }
}

/**
 * A duplicate fix — the same one delivered by several providers in the same millisecond. Compared by timestamp
 * and coarse coordinates only; bearing may differ between Fused and LocationManager even for the same fix.
 */
private fun MapCanvasViewModel.isDuplicateFix(fix: GpsFix): Boolean =
    (fix.time - lastGpsTime) < MapCanvasViewModel.GPS_DEDUPE_MS &&
        kotlin.math.abs(fix.lat - lastGpsLat) < 1e-6 &&
        kotlin.math.abs(fix.lon - lastGpsLon) < 1e-6

/** Remember the fix the dedupe compares against. */
private fun MapCanvasViewModel.rememberFix(fix: GpsFix) {
    lastGpsLat = fix.lat
    lastGpsLon = fix.lon
    lastGpsTime = fix.time
}

/** The throttled road lookups one fix feeds: the allowed speed, the street label and the shared status. */
private fun MapCanvasViewModel.resolveRoadContext(fix: GpsFix) {
    resolveMaxSpeed(fix.lat, fix.lon)
    resolveCurrentRoad(fix.lat, fix.lon, fix.markerBearing)
    // Publish the fresh speed into the shared free-driving status (the road half follows
    // from the lookup above; spec: `current-road-info` — One free-driving road/speed status
    // feeds every surface and the notification).
    publishFreeDrivingStatus(fix.speedKmH)
}

/** Point the follow anchor at the mode in force, and re-resolve it into the visible map area. */
private fun MapCanvasViewModel.syncActiveAnchor(isNavigating: Boolean) {
    val activeAnchor = if (isNavigating) routingAnchor else freeDrivingAnchor
    if (activeAnchor == _uiState.value.activeFollowAnchor) return
    _uiState.value = _uiState.value.copy(activeFollowAnchor = activeAnchor)
    publishResolvedAnchor(activeAnchor)
}

/** @param fix the fix being read; @return its freshest direction signal, or -1 when the provider has none */
private fun freshestBearing(fix: GpsFix): Double =
    if (!fix.markerBearing.isNaN()) fix.markerBearing else -1.0

/**
 * The marker while the map is not following: it is a Compose overlay, so it tracks every fix immediately,
 * independent of the render cadence, and the map re-renders at a bounded interval once the marker moved far
 * enough.
 */
private fun MapCanvasViewModel.nonFollowTick(
    markerLat: Double,
    markerLon: Double,
    bearing: Double,
    accuracy: Double
) {
    updateMarkerState(markerLat, markerLon, bearing, accuracy)
    val nowMs = System.currentTimeMillis()
    val dist = distanceMeters(lastMarkerLat, lastMarkerLon, markerLat, markerLon)
    if ((dist > 5.0 || lastMarkerLat.isNaN()) &&
        nowMs - lastNonFollowMarkerRenderMs >= MapCanvasViewModel.NON_FOLLOW_MARKER_RENDER_INTERVAL_MS
    ) {
        lastMarkerLat = markerLat
        lastMarkerLon = markerLon
        lastNonFollowMarkerRenderMs = nowMs
        renderMap()
    }
}

/**
 * One fix in follow mode: the marker, the map rotation, the auto-zoom and — when the viewport moved — the
 * anchor-centered frame.
 *
 * @return the centre the frame was rendered at, which is what the next fix measures its distance against
 */
private fun MapCanvasViewModel.followTick(
    fix: GpsFix,
    markerLat: Double,
    markerLon: Double,
    isNavigating: Boolean,
    rendered: RenderedFollowCenter
): RenderedFollowCenter {
    // Update smoothed center on every distinct GPS fix so the EMA
    // never has to catch up after a coalesced tick.
    val smoothed = smoothCenter(markerLat, markerLon)

    // In follow mode the GPS marker represents the current vehicle position and must be drawn at the raw
    // (or navigation-filtered) GPS fix, not at the smoothed camera center. Otherwise the marker drifts away
    // from the road/track when the camera lags behind.
    val isNorthUp = followIsNorthUp()
    // The marker arrow tracks the freshest direction signal so it points along the new driving direction
    // immediately after a turn, while the map rotation uses the smoothed value and rotates at its own pace.
    val markerBearingRaw = if (!fix.markerBearing.isNaN()) fix.markerBearing else lastUsedBearing
    // Orientation mode must NOT influence the arrow: north-up is a map-rotation choice, not a
    // bearing-availability state (spec: gps-location-marker).
    // Feed the marker state to the renderer (snapshotted into the next render job) AND to the overlay state
    // directly — the overlay must show the latest fix immediately, not wait for the next rendered frame.
    updateMarkerState(markerLat, markerLon, computeMarkerBearing(isNorthUp, markerBearingRaw), fix.accuracy)

    val effectiveBearing = if (!fix.smoothedBearing.isNaN()) fix.smoothedBearing else lastUsedBearing
    val angle = followMapAngle(isNorthUp, effectiveBearing)

    // Distance since last actual render; used to decide whether a new native render is worth the cost.
    val distance = distanceSinceRendered(smoothed, rendered)
    val positionChanged = distance > 5.0 || rendered.lat.isNaN()
    val angleChanged = !isAngleSame(angle, _uiState.value.viewport.angle)
    // Single-follow-center (delta fix-follow-vehicle-jumps): position
    // scroll is owned by the display loop (blit within the overrun margin),
    // so a fix no longer triggers a render on its own. Renders fire for
    // rotation changes, zoom commits, and the initial frame before the
    // display loop has a position.
    val displayActive = !followDisplayLat.isNaN() && !followDisplayLon.isNaN()
    val shouldRender = (positionChanged && !displayActive) || angleChanged

    // Anchor-centered follow framing (spec: smooth-follow — Anchor-centered follow framing): one place applies
    // the anchor — the render target. The follow blit then carries the prediction drift only, and the marker
    // overlay needs no anchor of its own. viewport.center stays the geo position at the screen center (the
    // anchor center in follow mode), so gesture math and the mini-map keep working unchanged.
    //
    // Single follow center (delta fix-follow-vehicle-jumps): the frame is anchored on the DISPLAYED (eased
    // predicted) position, not on the raw fix — the renderer target stays on the position the display loop
    // scrolls, and the marker (same source) stays on the road.
    val renderMag = zoomWalk.renderMag(_uiState.value.viewport.magnification)
    val (targetLat, targetLon) = followRenderTarget(
        followRenderCenterLat(), followRenderCenterLon(), renderMag, angle
    )
    // Always keep renderer's target viewport current so the next
    // render (coalesced or not) is centered on the anchor center.
    mapRenderer?.prepareViewport(targetLat, targetLon, renderMag, angle)

    // Coalesce follow-mode renders so GPS ticks cannot overrun the render pipeline.
    val now = timeSource.nowMillis()
    val throttleElapsed = now - lastFollowRenderMs >= MapCanvasViewModel.GPS_FOLLOW_RENDER_INTERVAL_MS
    if (!throttleElapsed && shouldRender) return rendered

    // Compute the new magnification first so the viewport state is updated
    // once and only one render is requested. Two consecutive renders with
    // different zoom levels produced scaled "wrong zoom" frames.
    val autoZoom = if (positionChanged && _uiState.value.autoZoomEnabled) {
        commitAutoZoom(markerLat, markerLon, isNavigating, now)
    } else {
        AutoZoomCommit(_uiState.value.viewport.magnification, false)
    }

    // Center renders only for rotation, zoom, or the initial frame — the
    // display loop scrolls position within the overrun margin (spec:
    // smooth-follow — Prediction state update). An exact double comparison
    // would re-render on every GPS tick (sub-meter jitter) — that caused
    // an endless render loop.
    val viewportMoved = shouldRender || autoZoom.mag != _uiState.value.viewport.magnification
    if (!viewportMoved) {
        // No viewport motion; marker stays at the raw GPS fix via the overlay.
        return rendered
    }
    return commitFollowViewport(autoZoom.mag, angle, autoZoom.committed)
}

/** Whether the map is north-up in the mode in force (spec: compass-settings — Per-mode orientation). */
private fun MapCanvasViewModel.followIsNorthUp(): Boolean = when (mode) {
    MapMode.NAVIGATION, MapMode.FREE_DRIVE -> _uiState.value.navNorthUp
    MapMode.BROWSE -> _uiState.value.freeFormNorthUp
}

/** @return the distance from the smoothed centre to the one the last frame was rendered at, or infinity when there is none */
private fun MapCanvasViewModel.distanceSinceRendered(
    smoothed: Pair<Double, Double>,
    rendered: RenderedFollowCenter
): Double =
    if (rendered.lat.isNaN()) Double.POSITIVE_INFINITY
    else distanceMeters(smoothed.first, smoothed.second, rendered.lat, rendered.lon)

/**
 * The map rotation one follow fix commits: the eased course, clamped to the per-render rate — 0 while north-up
 * is selected, and the last used angle when no usable course is available yet.
 */
private fun MapCanvasViewModel.followMapAngle(isNorthUp: Boolean, effectiveBearing: Double): Double {
    // Map rotation uses the location layer's smoothed bearing; the marker arrow uses the freshest bearing (no
    // added lag). Provider knowledge (Fused vs LocationManager) stays inside LocationService.
    val smoothedAngle =
        if (!isNorthUp && !effectiveBearing.isNaN()) computeMapAngle(isNorthUp, effectiveBearing) else Double.NaN
    val renderedAngle = normalizeAngle(mapRenderer?.renderedAngle ?: _uiState.value.viewport.angle)
    // "Always north" commits 0 on EVERY update: the last-angle fallback is a follow-direction rule only, so a
    // stale heading-up angle can never rotate the map while north-up is selected (spec: compass-settings —
    // "Switching to north-up while driving stops further rotation"; gps-render-coalescing — "Course
    // unavailable").
    val angle = when {
        isNorthUp -> 0.0
        !smoothedAngle.isNaN() -> easedAngle(smoothedAngle, renderedAngle)
        // Follow direction without a valid course yet: stay at the last used follow-direction angle (or
        // North-Up if none) so the map neither spins nor snaps to north (spec: gps-render-coalescing —
        // "Keep last valid course bearing").
        !lastUsedAngle.isNaN() -> lastUsedAngle
        else -> 0.0
    }
    if (!effectiveBearing.isNaN()) lastUsedBearing = effectiveBearing
    // Only follow-direction angles are remembered: a north-up period must not erase the last driving direction,
    // so switching back to follow direction without a usable bearing resumes it instead of snapping to north
    // (design D2).
    if (!isNorthUp && !angle.isNaN()) lastUsedAngle = angle
    return angle
}

/**
 * One eased rotation step from [renderedAngle] toward [smoothedAngle]: the rendered angle while the delta is
 * below the perceptible threshold, else a step clamped to the per-render rate.
 */
private fun MapCanvasViewModel.easedAngle(smoothedAngle: Double, renderedAngle: Double): Double {
    val deltaDeg = Math.toDegrees(normalizeAngle(smoothedAngle - renderedAngle))
    if (kotlin.math.abs(deltaDeg) < MIN_BEARING_DELTA_DEG) return renderedAngle
    val maxDeltaRad = Math.toRadians(MAX_ANGLE_RATE_DEG_PER_RENDER)
    val deltaRad = normalizeAngle(smoothedAngle - renderedAngle)
    return normalizeAngle(renderedAngle + deltaRad.coerceIn(-maxDeltaRad, maxDeltaRad))
}

/** Track turn waypoint passage for the post-turn hold. */
private fun MapCanvasViewModel.trackTurnPassage(turnDist: Double) {
    if (!turnDist.isNaN() && turnDist < 0 && turnPassedDistance.isNaN()) {
        turnPassedDistance = 0.0
        return
    }
    if (!turnPassedDistance.isNaN()) {
        turnPassedDistance += 5.0
        if (turnPassedDistance > 600.0) turnPassedDistance = Double.NaN
        return
    }
    if (!turnDist.isNaN() && turnDist > 0) turnPassedDistance = Double.NaN
}

/**
 * One auto-zoom evaluation for a follow fix: the speed, turn, curve and post-turn targets, committed as one
 * fractional step toward the fastest of them.
 *
 * Design D1 (spec: auto-speed-zoom — Smooth zoom transitions): the fractional target is committed without
 * integer rounding. The first commit jumps straight to the target (keeps the spec's "Speed unknown" scenario);
 * later commits converge via a distance-proportional step (ZOOM_CONVERGENCE_GAIN × remaining gap, capped at ≤ 0.5
 * levels per update) — fast when far away, gentle when near, so speed-noise target jitter is damped instead of
 * chased (no zoom "pumping"). stepToward returns current unchanged below epsilon → no commit, and since the mag
 * did not change, no re-render either.
 */
private fun MapCanvasViewModel.commitAutoZoom(
    markerLat: Double,
    markerLon: Double,
    isNavigating: Boolean,
    now: Long
): AutoZoomCommit {
    val currentMag = _uiState.value.viewport.magnification
    val navState = _navigationViewModel?.state?.value
    val rawSpeed = autoZoomSpeedKmH(
        isNavigating = isNavigating,
        engineSpeedKmH = navState?.currentSpeedKmH ?: Double.NaN,
        ownSpeedKmH = _uiState.value.currentSpeedKmH
    )
    val filteredSpeed = filterSpeed(rawSpeed)
    val speedTarget = SpeedZoomTable.compute(filteredSpeed)

    val turnDist = navState?.nextStep?.remainingMeters ?: Double.NaN
    val turnFloor = computeTurnBoost(turnDist)
    val curveDist = findNearestCurve(markerLat, markerLon)
    val curveFloor = computeTurnBoost(curveDist)

    trackTurnPassage(turnDist)

    val postTurnFloor = if (!turnPassedDistance.isNaN() && turnPassedDistance <= 600.0) 15.0 else 0.0
    val finalTarget = maxOf(speedTarget, turnFloor, curveFloor, postTurnFloor)
    val currentBand = SpeedZoomTable.bandIndex(filteredSpeed)

    if (autoZoomSuspended && currentBand != lastSpeedBandIndex) {
        setAutoZoomSuspended(false)
    }
    if (autoZoomSuspended) return AutoZoomCommit(currentMag, false)

    val target = finalTarget.coerceIn(MapCanvasViewModel.MIN_MAG, MapCanvasViewModel.MAX_MAG)
    val hasCommitted = lastAutoZoomCommitMs > 0L
    val stepped = if (hasCommitted) SpeedZoomTable.stepToward(currentMag, target) else target
    lastSpeedBandIndex = currentBand
    if (stepped == currentMag) {
        if (logCount++ % 30 == 0) {
            Log.d(MapCanvasViewModel.TAG, "autoZoom hold speed=" + diagnosticNumber("%.1f", filteredSpeed) +
                    "target=$target current=$currentMag")
        }
        return AutoZoomCommit(currentMag, false)
    }
    currentTargetMag = target
    lastAutoZoomCommitMs = now
    // The speed target is recorded immediately, but the display
    // must not land the whole difference in one frame: start (or
    // extend) the bounded walk from the displayed frame.
    beginZoomWalk(stepped)
    Log.d(MapCanvasViewModel.TAG, "autoZoom commit speed=" + diagnosticNumber("%.1f", filteredSpeed) +
            "target=$target mag=$stepped")
    return AutoZoomCommit(stepped, true)
}

/**
 * Commit the follow frame's viewport and ask for its render.
 *
 * @return the centre the frame is rendered at, which the next fix measures its distance against
 */
private fun MapCanvasViewModel.commitFollowViewport(
    newMag: Double,
    angle: Double,
    zoomCommitted: Boolean
): RenderedFollowCenter {
    // Track the position the frame is anchored on (displayed center,
    // or the marker fix before the display loop is active) so the next
    // distance check is against the actual rendered center.
    val renderedLat = followRenderCenterLat()
    val renderedLon = followRenderCenterLon()
    // Committed center = anchor center for the magnification the frame will
    // actually be rendered at: the walk's current step while one is pending
    // (a walk renders the step, not the recorded target).
    val renderedMag = zoomWalk.renderMag(newMag)
    val (commitLat, commitLon) = followRenderTarget(renderedLat, renderedLon, renderedMag, angle)
    _uiState.value = _uiState.value.copy(
        viewport = _uiState.value.viewport.copy(
            centerLat = commitLat,
            centerLon = commitLon,
            angle = normalizeAngle(angle),
            magnification = newMag
        ),
        // Auto-zoom display-animation tick (spec: smooth-zoom):
        // bumped only on auto-zoom commits — the screen starts
        // the ~500 ms center-anchored easing on this.
        autoZoomCommitTick = if (zoomCommitted) {
            _uiState.value.autoZoomCommitTick + 1
        } else {
            _uiState.value.autoZoomCommitTick
        }
    )
    mapRenderer?.prepareViewport(commitLat, commitLon, newMag, angle)
    // In follow mode the marker represents the current vehicle position and
    // is drawn by the Compose overlay at the raw/navigation GPS fix, projected
    // against the emitted frame viewport (which is anchor-centered). The
    // viewport moved — render the anchor-centered frame.
    renderMap()
    lastFollowRenderMs = timeSource.nowMillis()
    return RenderedFollowCenter(renderedLat, renderedLon)
}
