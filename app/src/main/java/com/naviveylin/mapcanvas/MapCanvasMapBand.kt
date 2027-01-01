package com.naviveylin.mapcanvas

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.runtime.MutableState
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.unit.IntSize
import android.content.Context
import com.naviveylin.core.geometry.OverrunWindow
import com.naviveylin.core.guidance.RoutePoiLabel
import com.naviveylin.ui.route.RoutePanelUiState

import android.util.Log
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.size
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.focusTarget
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.key.onKeyEvent
import androidx.compose.ui.input.pointer.PointerEventType
import androidx.compose.ui.input.pointer.PointerInputChange
import androidx.compose.ui.input.pointer.PointerType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import com.naviveylin.R
import com.naviveylin.core.geometry.ProjectionUtils
import kotlin.math.abs
import com.naviveylin.mapstate.MapCanvasUiState
import com.naviveylin.mapstate.MapCanvasViewModel
import com.naviveylin.mapstate.disengageFollowMode
import com.naviveylin.mapstate.onLongPress
import com.naviveylin.mapstate.onManualRotationStart
import com.naviveylin.mapstate.openSearch
import com.naviveylin.mapstate.renderMap
import com.naviveylin.mapstate.retryRender
import com.naviveylin.mapstate.saveViewport
import com.naviveylin.mapstate.sessionHoldsCamera
import com.naviveylin.mapstate.setScreenSize
import com.naviveylin.mapstate.updateAngle
import com.naviveylin.mapstate.updateCenter
import com.naviveylin.mapstate.updateMagnification
import com.naviveylin.mapstate.zoomIn
import com.naviveylin.mapstate.zoomOut
import com.naviveylin.mapoverlay.LocationMarkerOverlay
import com.naviveylin.mapoverlay.MapGestureCallbacks
import com.naviveylin.mapoverlay.RoutePoiLabelOverlay
import com.naviveylin.mapoverlay.RouteSegmentHighlightOverlay
import com.naviveylin.mapoverlay.dispatchMapCanvasKey
import com.naviveylin.mapoverlay.mapGestureHandler


/**
 * The phone map screen's [MapLayer.MAP] band content: the rendered frame with its gesture handling, the
 * analysed-route highlight, the displayed frame transform and the loading/error states. Moved out of
 * `MapCanvasScreen.kt` verbatim by `2026-10-25-fix-map-canvas-screen-file-size`; the band's own
 * `Modifier.zIndex`/`testTag` wrapper stayed in the screen, so the overlay layer stack and its
 * back-handler registration order are still decided there.
 */

/** Logcat tag of the phone map screen, kept identical to the file the band was split out of. */
private const val TAG = "MapCanvasScreen"

@Composable
internal fun BoxScope.MapCanvasMapBandContent(
    state: MapCanvasUiState,
    viewModel: MapCanvasViewModel,
    routeState: RoutePanelUiState,
    surfaceColor: Color,
    context: Context,
    animateDiscreteZoom: (Offset) -> Unit,
    animateDiscreteZoomToCenter: () -> Unit,
    freezeZoomAnimationForGesture: () -> Unit,
    panWindowOffset: () -> OverrunWindow.DisplayOffset?,
    commitPanCenter: () -> Unit,
    requestPanRecenter: (Boolean) -> Unit,
    attributionInteractionTickState: MutableState<Int>,
    canvasSizeState: MutableState<IntSize>,
    crossfadeAlphaState: MutableState<Float>,
    crossfadeAnchorState: MutableState<Offset>,
    crossfadeAngleState: MutableState<Float>,
    crossfadeBitmapState: MutableState<ImageBitmap?>,
    crossfadePivotState: MutableState<Offset>,
    crossfadeScaleState: MutableState<Float>,
    followActiveState: MutableState<Boolean>,
    followDisplayLatState: MutableState<Double>,
    followDisplayLonState: MutableState<Double>,
    followOffsetXState: MutableState<Float>,
    followOffsetYState: MutableState<Float>,
    gestureActiveState: MutableState<Boolean>,
    gestureBaseScaleState: MutableState<Float>,
    gestureCentroidState: MutableState<Offset>,
    gesturePanState: MutableState<Offset>,
    gesturePivotState: MutableState<Offset>,
    gestureRotationState: MutableState<Float>,
    gestureSmoothFactorState: MutableState<Float>,
    gestureZoomState: MutableState<Float>,
    lastPanRenderRequestMsState: MutableState<Long>,
    panDisplayLatState: MutableState<Double>,
    panDisplayLonState: MutableState<Double>,
    panGestureActiveState: MutableState<Boolean>,
    panOffsetXState: MutableState<Float>,
    panOffsetYState: MutableState<Float>,
    rotationHoldActiveState: MutableState<Boolean>,
    zoomAnchorState: MutableState<Offset>,
    zoomAnimScaleState: MutableState<Float>,
    routePoiLabel: RoutePoiLabel? = null
) {
    when {
        state.isLoading && state.renderedBitmap == null -> {
            CircularProgressIndicator(
                modifier = Modifier.align(Alignment.Center)
            )
        }

        state.error != null && state.renderedBitmap == null -> {
            Column(
                modifier = Modifier.align(Alignment.Center),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Text(
                    text = state.error ?: stringResource(R.string.unknown_error),
                    color = MaterialTheme.colorScheme.error,
                    style = MaterialTheme.typography.bodyLarge
                )
                Spacer(modifier = Modifier.height(16.dp))
                Button(onClick = { viewModel.retryRender() }) {
                    Text(stringResource(R.string.retry))
                }
            }
        }

        else -> {
            // Display offset of the frame currently on screen: the follow-mode
            // prediction drift in follow mode, the pan overrun window otherwise
            // (spec: canvas-overrun — Overrun window shift for pan). Exactly one
            // of the two is non-zero: a pan disengages follow mode, and the
            // follow display loop resets its offsets whenever follow is off.
            //
            // A route-planning session that holds the camera (spec:
            // `route-planning-session` — Session holds the camera while active) draws
            // with **no** offset: the session's fits (route overview, analysed segment)
            // place the content in the free area by the viewport alone, so a follow
            // drift offset of up to the overrun margin (240 px here) would shift the
            // drawn frame and the overlays away from what the fit computed — the
            // analysed leg looked centred in the model and sat off-centre/clipped at
            // the bottom or a side on the device (owner finding, 2026-10-03).
            val sessionOwnsViewport = viewModel.sessionHoldsCamera()
            val displayOffsetX = followDisplayOffset(
                followActiveState.value, sessionOwnsViewport, followOffsetXState.value, panOffsetXState.value
            )
            val displayOffsetY = followDisplayOffset(
                followActiveState.value, sessionOwnsViewport, followOffsetYState.value, panOffsetYState.value
            )
            // The ONE displayed viewport of that frame, handed to both overlays below:
            // the frame's own viewport moved by the offset the frame is drawn with
            // (spec: smooth-follow — A pan offset lands the overlay on the frame's own
            // shift). The mode selects this derivation's input — the anchor-centred
            // viewport in follow, the committed one in pan — never the projection.
            val displayedViewport = state.renderViewport?.let { frame ->
                val (lat, lon) = displayedViewportCenter(
                    frame.lat, frame.lon, frame.mag, frame.angle,
                    displayOffsetX, displayOffsetY,
                    canvasSizeState.value.width, canvasSizeState.value.height,
                    context.resources.displayMetrics.densityDpi.toDouble()
                )
                MapRenderer.RenderViewport(lat, lon, frame.mag, frame.angle)
            }

            // Map canvas with gesture handling
            // Single pointerInput block handles all gestures to avoid conflicts
            val gestureStates = MapGestureStates(
                attributionInteractionTick = attributionInteractionTickState,
                canvasSize = canvasSizeState,
                crossfadePivot = crossfadePivotState,
                gestureActive = gestureActiveState,
                gestureBaseScale = gestureBaseScaleState,
                gestureCentroid = gestureCentroidState,
                gesturePan = gesturePanState,
                gesturePivot = gesturePivotState,
                gestureRotation = gestureRotationState,
                gestureSmoothFactor = gestureSmoothFactorState,
                gestureZoom = gestureZoomState,
                lastPanRenderRequestMs = lastPanRenderRequestMsState,
                panDisplayLat = panDisplayLatState,
                panDisplayLon = panDisplayLonState,
                panGestureActive = panGestureActiveState,
                panOffsetX = panOffsetXState,
                panOffsetY = panOffsetYState,
                rotationHoldActive = rotationHoldActiveState,
                zoomAnchor = zoomAnchorState,
                zoomAnimScale = zoomAnimScaleState
            )
            val gestureActions = MapGestureActions(
                animateDiscreteZoom = animateDiscreteZoom,
                animateDiscreteZoomToCenter = animateDiscreteZoomToCenter,
                freezeZoomAnimationForGesture = freezeZoomAnimationForGesture,
                commitPanCenter = commitPanCenter,
                requestPanRecenter = requestPanRecenter,
                panWindowOffset = panWindowOffset
            )
            Canvas(
                modifier = Modifier
                    .fillMaxSize()
                    .focusTarget()
                    .onSizeChanged { size ->
                        viewModel.setScreenSize(size.width, size.height)
                        canvasSizeState.value = size
                    }
                    // Live gesture transform on the current bitmap: rotation,
                    // zoom, and pan are applied visually with no render calls
                    // until the gesture ends (onRenderRequested commits).
                    // The rotation AND zoom pivot at the finger midpoint
                    // (gesturePivotState.value, FROZEN at the gesture-start midpoint): the
                    // geographic point under the midpoint at gesture start stays
                    // under the midpoint for the whole gesture, and the
                    // gesture-end commit adjusts the viewport center so the
                    // anchor holds in the rendered frame (design D1/D2, spec:
                    // Rotation anchored at the finger midpoint). Rotating around
                    // an off-center pivot can expose empty corners at large
                    // angles (accepted — the overrun buffer margin covers
                    // moderate angles; standard map-app behavior).
                    .graphicsLayer {
                        // Rotation display-layer hold (design D1): between gesture
                        // end and render land the display keeps the final angle by
                        // rotating the current front buffer by the angle gap
                        // (committed − front-buffer) — derived from the SAME
                        // collected state the draw reads, so the rotation zeroes
                        // atomically with the committed bitmap swap (no one-frame
                        // double-rotation twist). rotationDisplayTheta is pure.
                        val theta = rotationDisplayTheta(
                            gestureRotationState.value, rotationHoldActiveState.value,
                            state.renderViewport?.angle, state.viewport.angle
                        )
                        val s = gestureZoomState.value
                        // Pivot: the frozen gesture-start midpoint during the
                        // gesture; the gesture-end midpoint (crossfadePivotState.value) while
                        // the rotation hold is armed, so the held rotation and the
                        // render-land crossfade pivot around the commit's focal
                        // point (D2) — the same point the committed render rotates
                        // around.
                        val pivot = if (rotationHoldActiveState.value && crossfadePivotState.value != Offset.Zero) {
                            crossfadePivotState.value
                        } else {
                            gesturePivotState.value
                        }
                        val t = gestureTransformTranslation(
                            theta, s, pivot, size, gesturePanState.value
                        )
                        translationX = t.x
                        translationY = t.y
                        rotationZ = normalizeDegrees(Math.toDegrees(theta.toDouble())).toFloat()
                        scaleX = s
                        scaleY = s
                        // Pivot at the finger midpoint (fraction of the layer
                        // size); fall back to the screen center when unset.
                        val pw = size.width
                        val ph = size.height
                        transformOrigin = if (pw > 0f && ph > 0f &&
                            pivot.x.isFinite() && pivot.y.isFinite() &&
                            (pivot != Offset.Zero || theta != 0f)
                        ) {
                            TransformOrigin(
                                (pivot.x / pw).coerceIn(0f, 1f),
                                (pivot.y / ph).coerceIn(0f, 1f)
                            )
                        } else {
                            TransformOrigin(0.5f, 0.5f)
                        }
                    }
                    .mapGestureHandler(
                        // The long-press duration is the configured setting, not a literal
                        // (spec: map-long-press-timeout — The long-press timeout is a
                        // configuration, not a literal).
                        longPressTimeoutMs = state.longPressTimeoutMs.toLong(),
                        callbacks = MapGestureTarget(viewModel, context, gestureStates, gestureActions)
                    )
                    // Scroll-wheel zoom (emulator/testing)
                    .pointerInput(Unit) {
                        awaitEachGesture {
                            val event = awaitPointerEvent()
                            val change = event.changes.firstOrNull() ?: return@awaitEachGesture
                            val isMouseScroll = change.type == PointerType.Mouse &&
                                event.type == PointerEventType.Scroll
                            handleScrollZoom(
                                change = change,
                                isMouseScroll = isMouseScroll,
                                viewportSize = size,
                                viewModel = viewModel,
                                context = context,
                                attributionInteractionTickState = attributionInteractionTickState,
                                animateDiscreteZoom = animateDiscreteZoom,
                            )
                        }
                    }
                    .onKeyEvent { event ->
                        dispatchMapCanvasKey(
                            event = event,
                            onOpenSearch = { viewModel.openSearch() },
                            onZoomIn = {
                                attributionInteractionTickState.value++
                                viewModel.disengageFollowMode()
                                viewModel.zoomIn()
                                viewModel.renderMap()
                                animateDiscreteZoomToCenter()
                            },
                            onZoomOut = {
                                attributionInteractionTickState.value++
                                viewModel.disengageFollowMode()
                                viewModel.zoomOut()
                                viewModel.renderMap()
                                animateDiscreteZoomToCenter()
                            }
                        )
                    }
            ) {
                val canvasWidth = size.width
                val canvasHeight = size.height

                drawRect(color = surfaceColor)

                state.renderedBitmap?.let { bitmap ->
                    // Overrun frame: drawn at natural size, positioned by the
                    // display offset within the overrun margin.
                    drawFrontFrame(
                        bitmap, canvasWidth.toFloat(), canvasHeight.toFloat(),
                        displayOffsetX, displayOffsetY,
                        zoomAnimScaleState.value, zoomAnchorState.value, 1f
                    )
                }

                // smooth-zoom render-completion crossfade (zoom-transition-
                // scaling delta): the scaled old frame fades out over the
                // swapped-in rendered frame — no single-frame content jump.
                crossfadeBitmapState.value?.let { old ->
                    if (crossfadeAlphaState.value > 0f) {
                        drawFrontFrame(
                            old, canvasWidth.toFloat(), canvasHeight.toFloat(),
                            displayOffsetX, displayOffsetY,
                            crossfadeScaleState.value, crossfadeAnchorState.value, crossfadeAlphaState.value,
                            crossfadeAngleState.value, crossfadePivotState.value
                        )
                    }
                }
            }

            // Analysed route step (spec: route-analysis): the polyline range the
            // selected step owns, drawn on a layer ABOVE the rendered frame and
            // BELOW the markers/pins, so the route's own paint stays visible around
            // the highlight and no pin is hidden. Same viewport source as the
            // markers (the displayed bitmap), and the same pan/zoom display
            // transform, so the highlight rides the map content it belongs to.
            if (state.renderedBitmap != null) {
                RouteSegmentHighlightOverlay(
                    polylineLats = routeState.routeEntry?.latitudes,
                    polylineLons = routeState.routeEntry?.longitudes,
                    segment = routeState.analysedSegment,
                    viewport = displayedViewport,
                    dpi = context.resources.displayMetrics.densityDpi.toDouble(),
                    dark = state.isDarkPresentation,
                    zoomScale = zoomAnimScaleState.value,
                    zoomAnchor = zoomAnchorState.value
                )
            }

            // The place the route passes (spec: route-poi-label): a name-only pill on the POI's own
            // projected position, above the markers so the place stays visible under its name, and
            // hidden when its anchor leaves the visible map area.
            RoutePoiLabelBand(routePoiLabel, displayedViewport, context)

            // GPS marker is rendered as a Compose overlay on top of the rendered map,
            // never baked into cached tiles or reusable buffers (spec: gps-location-marker).
            // Projection uses the front-buffer viewport so the marker stays anchored
            // to the bitmap actually on screen. No bitmap yet → no marker: there is no
            // displayed frame to project against.
            if (state.renderedBitmap != null) {
                // In follow mode the marker rides the displayed (eased predicted)
                // position so it glides with the blitted map; the viewport is
                // centered on the same position so the marker lands on the road.
                val markerLat = if (followActiveState.value) followDisplayLatState.value else state.gpsMarkerLat
                val markerLon = if (followActiveState.value) followDisplayLonState.value else state.gpsMarkerLon
                // The marker projects against the frame's ONE displayed viewport
                // derived above (spec: smooth-follow — A pan offset lands the overlay
                // on the frame's own shift): the follow input is the frame's own
                // anchor-centred viewport, the pan input the committed one, so the
                // offset is applied once in both modes and no overlay carries a
                // translate of its own.
                LocationMarkerOverlay(
                    lat = markerLat,
                    lon = markerLon,
                    bearing = state.gpsMarkerBearing,
                    accuracy = state.gpsMarkerAccuracy,
                    viewport = displayedViewport,
                    dpi = context.resources.displayMetrics.densityDpi.toDouble(),
                    zoomScale = zoomAnimScaleState.value,
                    zoomAnchor = zoomAnchorState.value,
                    dark = state.isDarkPresentation,
                    // The cue the off-screen branch draws must clear the columns the band reserves
                    // for its chrome — the same insets the framing resolves against (spec:
                    // gps-location-marker — The cue clears the inset columns).
                    insetLeftPx = viewModel.overlayInsetLeftPx,
                    insetTopPx = viewModel.overlayInsetTopPx,
                    insetRightPx = viewModel.overlayInsetRightPx,
                    insetBottomPx = viewModel.overlayInsetBottomPx
                )
            }
        }
    }
}

/**
 * Scroll-wheel zoom (emulator and desktop input): one discrete magnification step per wheel notch, animated from
 * the point the wheel is over. Split out of the canvas's pointer modifier, whose lambda is already the gesture
 * seam, so the four decisions above read where the wheel event is taken and not five blocks deep.
 */
/**
 * The route POI label band: the pill the phone draws over the map for the place the route passes
 * (spec: `route-poi-label` — Both variants draw the route POI label on the map). Drawn only while the
 * band has a displayed viewport to project the anchor against.
 */
@Composable
private fun RoutePoiLabelBand(
    label: RoutePoiLabel?,
    viewport: MapRenderer.RenderViewport?,
    context: Context
) {
    if (label == null || viewport == null) return
    RoutePoiLabelOverlay(
        label = label,
        viewport = viewport,
        dpi = context.resources.displayMetrics.densityDpi.toDouble()
    )
}

private fun handleScrollZoom(
    change: PointerInputChange,
    isMouseScroll: Boolean,
    viewportSize: IntSize,
    viewModel: MapCanvasViewModel,
    context: Context,
    attributionInteractionTickState: MutableState<Int>,
    animateDiscreteZoom: (Offset) -> Unit,
) {
    if (!isMouseScroll) return
    val deltaY = change.scrollDelta.y
    if (deltaY == 0f) return
    attributionInteractionTickState.value++
    val s = viewModel.uiState.value
    val mag = s.viewport.magnification
    val dir = if (deltaY < 0) 1 else -1
    val newMag = (mag + dir).coerceIn(
        MapCanvasViewModel.MIN_MAG, MapCanvasViewModel.MAX_MAG
    )
    if (newMag != mag) {
        viewModel.disengageFollowMode()
        val dpi = context.resources.displayMetrics.densityDpi.toDouble()
        val (clat, clon) = ProjectionUtils.zoomAtCursor(
            change.position.x.toDouble(), change.position.y.toDouble(),
            mag, newMag,
            viewportSize.width.toDouble(), viewportSize.height.toDouble(),
            s.viewport.centerLat, s.viewport.centerLon, dpi
        )
        viewModel.updateCenter(clat, clon)
        viewModel.updateMagnification(newMag)
        // smooth-zoom: animate the discrete zoom
        // anchored at the cursor position.
        animateDiscreteZoom(change.position)
    }
}

/**
 * The diagnostic word for one finished pan: whether the overrun window served it, was clamped, or was
 * unavailable (spec: map-pan-zoom — diagnosable without per-event output).
 */
private fun panWindowVerdict(window: OverrunWindow.DisplayOffset?): String = when {
    window == null -> "unavailable"
    window.clamped -> "clamped"
    else -> "served"
}

/** @return whether the overrun window serves the pan, so no re-centered render is needed */
private fun panWindowServed(window: OverrunWindow.DisplayOffset?): Boolean =
    window != null && !window.clamped

/** The gesture state holders one map canvas keeps, handed to [MapGestureTarget] as one value. */
private class MapGestureStates(
    val attributionInteractionTick: MutableState<Int>,
    val canvasSize: MutableState<IntSize>,
    val crossfadePivot: MutableState<Offset>,
    val gestureActive: MutableState<Boolean>,
    val gestureBaseScale: MutableState<Float>,
    val gestureCentroid: MutableState<Offset>,
    val gesturePan: MutableState<Offset>,
    val gesturePivot: MutableState<Offset>,
    val gestureRotation: MutableState<Float>,
    val gestureSmoothFactor: MutableState<Float>,
    val gestureZoom: MutableState<Float>,
    val lastPanRenderRequestMs: MutableState<Long>,
    val panDisplayLat: MutableState<Double>,
    val panDisplayLon: MutableState<Double>,
    val panGestureActive: MutableState<Boolean>,
    val panOffsetX: MutableState<Float>,
    val panOffsetY: MutableState<Float>,
    val rotationHoldActive: MutableState<Boolean>,
    val zoomAnchor: MutableState<Offset>,
    val zoomAnimScale: MutableState<Float>
)

/**
 * The map screen's own actions a gesture needs: the two discrete-zoom animations, the pan commit and its
 * re-center request, the zoom-animation park, and the overrun window's offset.
 */
private class MapGestureActions(
    val animateDiscreteZoom: (Offset) -> Unit,
    val animateDiscreteZoomToCenter: () -> Unit,
    val freezeZoomAnimationForGesture: () -> Unit,
    val commitPanCenter: () -> Unit,
    val requestPanRecenter: (Boolean) -> Unit,
    val panWindowOffset: () -> OverrunWindow.DisplayOffset?
)

/**
 * The map canvas's gesture callbacks: the single-finger pan, the two-finger pan/rotate/zoom, the long press, the
 * double tap and the gesture end, each as one method over the state holders the canvas keeps.
 *
 * A class rather than an anonymous object inside the composable: the eight gestures are separate rules, and each
 * one's body counts against its own function instead of against the band's composable.
 */
private class MapGestureTarget(
    private val viewModel: MapCanvasViewModel,
    private val context: Context,
    private val states: MapGestureStates,
    private val actions: MapGestureActions
) : MapGestureCallbacks {

    override fun onPan(dx: Float, dy: Float) {
        // Gesture-start side effects run once per gesture
        // (spec: render-performance — Pan hot path stays
        // off the frame budget): follow-mode disengagement
        // and the attribution interaction tick must not
        // repeat on every touch event.
        if (!states.panGestureActive.value) {
            states.panGestureActive.value = true
            states.attributionInteractionTick.value++
            // Leave follow mode on the framing the user sees
            // (spec: smooth-follow — anchor restored), then
            // pan from the displayed frame center.
            viewModel.disengageFollowMode()
            val start = viewModel.uiState.value
            states.panDisplayLat.value = start.viewport.centerLat
            states.panDisplayLon.value = start.viewport.centerLon
        }
        val s = viewModel.uiState.value
        val dpi = context.resources.displayMetrics.densityDpi.toDouble()
        // Chain the delta from the DISPLAYED center (not from
        // the committed viewport): the committed center only
        // follows at gesture end, so chaining off it would
        // make every event recompute from a stale base and
        // the content would lag the finger.
        val (newLat, newLon) = ProjectionUtils.dragDeltaToNewCenterRotated(
            dx.toDouble(), dy.toDouble(),
            s.viewport.angle,
            s.viewport.magnification,
            states.canvasSize.value.width.toDouble(), states.canvasSize.value.height.toDouble(),
            states.panDisplayLat.value, states.panDisplayLon.value, dpi
        )
        if (newLat.isNaN() || newLon.isNaN()) return
        // Same clamp the ViewModel applies on commit, so the
        // displayed and the committed center can never differ.
        states.panDisplayLat.value = newLat.coerceIn(-85.0, 85.0)
        states.panDisplayLon.value = newLon.coerceIn(-180.0, 180.0)
        // No render while the frame in hand still covers the
        // pan window (spec: canvas-overrun — Small pan uses
        // sub-region blit).
        actions.requestPanRecenter(false)
    }

    override fun onCentroidPan(dx: Float, dy: Float) {
        states.attributionInteractionTick.value++
        // Update the center state (no render); the visual
        // translation is applied to the current bitmap and
        // committed on gesture end.
        viewModel.disengageFollowMode()
        val s = viewModel.uiState.value
        val dpi = context.resources.displayMetrics.densityDpi.toDouble()
        val (newLat, newLon) = ProjectionUtils.dragDeltaToNewCenterRotated(
            dx.toDouble(), dy.toDouble(),
            s.viewport.angle,
            s.viewport.magnification,
            states.canvasSize.value.width.toDouble(), states.canvasSize.value.height.toDouble(),
            s.viewport.centerLat, s.viewport.centerLon, dpi
        )
        Log.d(TAG, "gesture centroidPan dx=" + dx + " dy=" + dy +
            " canvas=" + states.canvasSize.value.width + "x" + states.canvasSize.value.height +
            " angle=" + s.viewport.angle + " mag=" + s.viewport.magnification)
        viewModel.updateCenter(newLat, newLon)
        states.gesturePan.value += Offset(dx, dy)
    }

    override fun onRotate(angleDeltaRadians: Double) {
        states.attributionInteractionTick.value++
        // A new gesture supersedes any held rotation from
        // the previous one (design D1 fallback).
        states.rotationHoldActive.value = false
        // Disengage follow mode + clear north-up immediately;
        // the angle is applied visually to the current bitmap
        // and committed on gesture end.
        viewModel.onManualRotationStart()
        states.gestureRotation.value += angleDeltaRadians.toFloat()
    }

    override fun onGestureCentroid(centroid: Offset) {
        // A single-finger pan that grew a second finger: the
        // multi-touch commit math builds on the viewport
        // center, so commit the displayed (panned) center
        // here and let the frame catch up. The pan window is
        // KEPT until the re-centered frame lands (clearing it
        // would snap the content back by the offset); the
        // frame loop releases it on that frame.
        if (states.panGestureActive.value) {
            states.panGestureActive.value = false
            actions.commitPanCenter()
            actions.requestPanRecenter(true)
        }
        // A new gesture supersedes any held rotation from the
        // previous one (design D1 fallback).
        states.rotationHoldActive.value = false
        // smooth-zoom: a pinch gesture takes over the
        // zoom display (design D3) — park any running
        // discrete-zoom animation at its current scale.
        actions.freezeZoomAnimationForGesture()
        // Clamp the pivot to the canvas: corrupted pointer
        // positions from multi-touch emulation would otherwise
        // produce a garbage zoom/rotation pivot (map swings away).
        val cw = states.canvasSize.value.width.toFloat()
        val ch = states.canvasSize.value.height.toFloat()
        states.gestureCentroid.value = if (cw > 0f && ch > 0f &&
            centroid.x.isFinite() && centroid.y.isFinite()) {
            Offset(centroid.x.coerceIn(0f, cw), centroid.y.coerceIn(0f, ch))
        } else {
            Offset(cw / 2f, ch / 2f)
        }
        // Rotation/zoom pivot = the finger midpoint
        // (design D1), FROZEN at the FIRST midpoint of
        // the gesture: a live pivot re-anchors the
        // accumulated rotation/zoom each frame and jumps
        // the map by (I − s·R(θ))·ΔC (archived
        // 2026-08-15-bugfix-rotation defect). The
        // centroid drift is carried by the pan
        // compensation (gestureTransformTranslation).
        if (!states.gestureActive.value) {
            states.gesturePivot.value = states.gestureCentroid.value
            states.gestureActive.value = true
        }
    }

    override fun onZoom(centroid: Offset, zoomFactor: Float) {
        states.attributionInteractionTick.value++
        // smooth-zoom: gesture takes over the zoom display.
        actions.freezeZoomAnimationForGesture()
        // Continuous zoom factor vs gesture start; applied
        // visually and committed on gesture end. Clamped to
        // the range the commit can actually deliver: the
        // committed magnification is clamped to
        // [GESTURE_MIN_MAG, MAX_MAG], so at the limits the
        // visual preview must not exceed the headroom —
        // otherwise the map zooms in visually and then
        // snaps back on gesture end.
        // Damped visual factor: track the raw cumulative
        // factor with a short exponential average so noisy
        // input cannot teleport the zoom level mid-gesture.
        // The commit keeps visual == commit parity.
        val rawFactor = clampGestureVisualZoom(
            zoomFactor, viewModel.uiState.value.viewport.magnification
        )
        states.gestureSmoothFactor.value = if (states.gestureSmoothFactor.value == 1f) {
            rawFactor
        } else {
            states.gestureSmoothFactor.value +
                (rawFactor - states.gestureSmoothFactor.value) * 0.4f
        }
        states.gestureZoom.value = states.gestureBaseScale.value * states.gestureSmoothFactor.value
    }

    override fun onLongPress(position: Offset) {
        fireLongPress(viewModel, context, position, states.canvasSize.value)
    }

    override fun onDoubleTap(position: Offset) {
        states.attributionInteractionTick.value++
        // spec: smooth-zoom — A double tap steps one level at its own
        // point. The step is committed at once (the viewport records
        // the target level) and the display eases toward it around the
        // tap point, through the same animation the zoom buttons and
        // the scroll wheel use.
        fireDoubleTap(
            viewModel, context, position, states.canvasSize.value
        ) { anchor -> actions.animateDiscreteZoom(anchor) }
    }

    override fun onRenderRequested() {
        states.attributionInteractionTick.value++
        // Gesture end: commit the accumulated multi-touch
        // changes to the viewport and render once with the
        // final angle/mag/center (correct label direction).
        val hasMultiTouchChanges = states.gestureRotation.value != 0f ||
            states.gestureZoom.value != 1f || states.gesturePan.value != Offset.Zero
        if (hasMultiTouchChanges) {
            commitMultiTouchGesture()
        }
        if (states.panGestureActive.value) {
            commitPanGesture()
        }
    }

    /** The multi-touch half of a gesture end: one focal-point rotation/zoom commit, then one render. */
    private fun commitMultiTouchGesture() {
        val s = viewModel.uiState.value
        Log.d(TAG, "gesture end rot=" + states.gestureRotation.value + " zoom=" + states.gestureZoom.value +
            " pan=" + states.gesturePan.value + " centroid=" + states.gestureCentroid.value +
            " mag=" + s.viewport.magnification + " angle=" + s.viewport.angle)
        val newAngle = normalizeRadians(s.viewport.angle + states.gestureRotation.value.toDouble())
        viewModel.updateAngle(newAngle)
        // continuous-pinch-zoom: commit the unrounded
        // fractional magnification — the visual preview
        // factor already equals the committed factor within
        // the headroom clamp, so no snap at gesture end.
        // Commit uses the detector's cumulative factor only —
        // the folded base scale is already committed in
        // viewport.magnification (visual continuity: display
        // = front buffer × gestureBaseScaleState.value × factor).
        val detectorFactor = states.gestureZoom.value / states.gestureBaseScale.value
        val newMag = gestureEndMagnification(s.viewport.magnification, detectorFactor)
        val rotationChanged = states.gestureRotation.value != 0f
        val zoomChanged = abs(newMag - s.viewport.magnification) > 1e-6
        if (rotationChanged || zoomChanged) {
            commitRotateZoom(s, newAngle, newMag, detectorFactor, zoomChanged)
        }
        // Full native render only when the angle or mag
        // changed (correct label direction); a pure pan
        // uses the fast tile path.
        // Fold the composed gesture scale into the
        // display layer: the screen keeps showing
        // frontBuffer × gestureZoomState.value (the exact gesture
        // preview) while the debounced render at the
        // fractional commit runs — the render-land handoff
        // resets the display scale when the buffer matches
        // (smooth-zoom D3/D4, no zoom-level snap between
        // gesture end and render completion).
        states.zoomAnchor.value = states.gestureCentroid.value
        states.zoomAnimScale.value = states.gestureZoom.value
        val needsFullRender = states.gestureRotation.value != 0f || states.gestureZoom.value != 1f
        // Rotation display-layer hold (design D1): arm the
        // derived rotation gap (committed − front-buffer
        // angle) until the re-render at the committed angle
        // lands — the frame loop disarms it when the front
        // buffer matches (mirror of the zoomAnimScaleState.value
        // handoff).
        states.rotationHoldActive.value = states.gestureRotation.value != 0f
        // Gesture-end midpoint: the hold and the
        // render-land crossfade pivot around this
        // point (the commit's focal point, D2).
        states.crossfadePivot.value = states.gestureCentroid.value
        states.gestureRotation.value = 0f
        states.gestureZoom.value = 1f
        states.gestureBaseScale.value = 1f
        states.gestureSmoothFactor.value = 1f
        states.gesturePan.value = Offset.Zero
        states.gestureCentroid.value = Offset.Zero
        states.gestureActive.value = false
        viewModel.renderMap(forceFullRender = needsFullRender)
    }

    /**
     * The focal-point commit (design D2, spec: Rotation anchored at the finger midpoint): the viewport center is
     * adjusted so the geo point under the finger midpoint stays under it after the combined rotate+zoom. Reduces
     * to zoomAtCursor for a pure zoom (Δ=0); a pure rotation also moves the center.
     */
    private fun commitRotateZoom(
        s: MapCanvasUiState,
        newAngle: Double,
        newMag: Double,
        detectorFactor: Float,
        zoomChanged: Boolean
    ) {
        val dpi = context.resources.displayMetrics.densityDpi.toDouble()
        val (clat, clon) = ProjectionUtils.rotateZoomAtFocalPoint(
            states.gestureCentroid.value.x.toDouble(), states.gestureCentroid.value.y.toDouble(),
            s.viewport.magnification, newMag,
            states.gestureRotation.value.toDouble(),
            states.canvasSize.value.width.toDouble(), states.canvasSize.value.height.toDouble(),
            s.viewport.centerLat, s.viewport.centerLon,
            s.viewport.angle, dpi
        )
        Log.d(TAG, "gesture commit angle=" + newAngle +
            " zoomFactor=" + detectorFactor +
            " mag=" + s.viewport.magnification + "->" + newMag +
            " focal=" + states.gestureCentroid.value +
            " canvas=" + states.canvasSize.value.width + "x" + states.canvasSize.value.height +
            " -> " + clat + "," + clon)
        viewModel.updateCenter(clat, clon)
        if (zoomChanged) viewModel.updateMagnification(newMag)
    }

    /**
     * The pan half of a gesture end (spec: map-pan-zoom — Touch-based pan): commit the displayed center and
     * persist it. A pan that stayed inside the overrun margin needs NO render — the frame in hand keeps serving
     * the shifted window; only a saturated (or missing) frame is re-centered.
     */
    private fun commitPanGesture() {
        states.panGestureActive.value = false
        val window = actions.panWindowOffset()
        actions.commitPanCenter()
        viewModel.saveViewport()
        if (PAN_DIAGNOSTICS_ENABLED) {
            logPanEnd(window)
        }
        if (!panWindowServed(window)) {
            states.lastPanRenderRequestMs.value = System.currentTimeMillis()
            viewModel.renderMap()
        }
    }

    /**
     * One line per gesture: whether the window was served, the applied offset and the magnification — the two
     * stuck states of a dead pan (renderer dropped the request / display applied a zero offset while the displayed
     * center moved) are distinguishable from logcat alone, with no coordinates and no per-event output (spec:
     * map-pan-zoom — diagnosable without per-event output).
     */
    private fun logPanEnd(window: OverrunWindow.DisplayOffset?) {
        Log.d(
            TAG,
            "pan end: window=" + panWindowVerdict(window) +
                " offsetPx=" + states.panOffsetX.value + "," + states.panOffsetY.value +
                " mag=" + viewModel.uiState.value.viewport.magnification
        )
    }
}
