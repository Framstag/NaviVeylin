package com.naviveylin.platform.map

import android.content.Context
import android.util.Log
import androidx.compose.runtime.MutableState
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.unit.IntSize
import com.naviveylin.core.follow.ZoomAnimation
import com.naviveylin.core.follow.ZoomWalk
import com.naviveylin.core.geometry.OverrunWindow
import com.naviveylin.feature.map.PanWindowRules
import com.naviveylin.mapstate.MapCanvasViewModel
import com.naviveylin.mapstate.renderMap
import com.naviveylin.mapstate.updateCenter

/** The display-animation and pan state holders one map canvas keeps, for [MapDisplayActions]. */
internal class MapDisplayStates(
    val crossfadeBitmap: MutableState<ImageBitmap?>,
    val crossfadeAlpha: MutableState<Float>,
    val crossfadeAngle: MutableState<Float>,
    val crossfadePivot: MutableState<Offset>,
    val gestureBaseScale: MutableState<Float>,
    val gestureZoom: MutableState<Float>,
    val lastPanRenderRequestMs: MutableState<Long>,
    val panDisplayLat: MutableState<Double>,
    val panDisplayLon: MutableState<Double>,
    val zoomAnchor: MutableState<Offset>,
    val zoomAnimScale: MutableState<Float>
)

/**
 * The map screen's display actions over those holders: the eased zoom animation, the crossfade it hands over to,
 * and the pan window that lets a panned frame follow the finger before a re-render.
 *
 * A class rather than local functions of the screen: each action is one rule, and its body then counts against its
 * own function instead of against the screen's composable.
 */
internal class MapDisplayActions(
    private val viewModel: MapCanvasViewModel,
    private val context: Context,
    private val zoomAnim: ZoomAnimation,
    private val states: MapDisplayStates,
    private val canvasSize: IntSize
) {

    /**
     * Ends a crossfade transition and gives up the frame copy it holds. The crossfade owns ONE frame-sized copy
     * at a time — created when a transition starts, replaced (never stacked) when another transition supersedes
     * it, and released here the moment the transition ends, so a finished gesture leaves no frame reference or
     * uploaded graphics allocation behind for the session (spec: `render-performance` — Animation frame
     * references are released when the transition completes). The previous rendered bitmap is NOT a copy: it is
     * the frame the UI state already holds, used as the crossfade's source.
     */
    fun endCrossfade() {
        states.crossfadeBitmap.value = null
        states.crossfadeAlpha.value = 0f
        states.crossfadeAngle.value = 0f
        states.crossfadePivot.value = Offset.Zero
    }

    /**
     * Starts/retracks the zoom animation toward the committed magnification (design D2/D3/D6). [anchor] is the
     * screen point that must stay visually fixed: screen center for buttons/keyboard/auto-zoom, cursor for the
     * wheel. Auto-zoom commits pass a longer duration (spec: smooth-zoom — auto-zoom commits animate at ~500 ms).
     */
    fun animateDiscreteZoom(anchor: Offset, durationMs: Long = 250L) {
        val s = viewModel.uiState.value
        val frontMag = s.renderViewport?.mag ?: return
        // Bounded display scale (spec: smooth-zoom - Zoom animation never exposes
        // uncovered map area): a walked step is inside the window by construction, so
        // this only guards a magnification change that ever lands un-walked.
        val target = ZoomWalk.displayScale(s.zoomAnimationTargetMag, frontMag)
        val now = System.currentTimeMillis()
        if (zoomAnim.active) {
            zoomAnim.retrack(target, anchor.x, anchor.y, now, durationMs)
        } else {
            zoomAnim.start(states.zoomAnimScale.value, target, anchor.x, anchor.y, now, durationMs)
        }
        states.zoomAnchor.value = anchor
    }

    /**
     * The screen point a zoom animation keeps visually fixed (spec: smooth-zoom - Geographic anchor stays fixed
     * during zoom animation): the resolved follow anchor pixel while a follow mode is active - the vehicle's own
     * position on the map - and the screen center otherwise. The marker overlay receives the same pivot, so the
     * vehicle cannot drift off its anchor slot while the animation plays.
     */
    fun zoomAnimationAnchor(): Offset =
        zoomAnimationAnchor(
            followMode = viewModel.uiState.value.followMode,
            anchor = viewModel.uiState.value.resolvedAnchor,
            canvasWidth = canvasSize.width,
            canvasHeight = canvasSize.height
        )

    /** Screen center (or follow anchor) for button/keyboard zoom and auto-zoom commits. */
    fun animateDiscreteZoomToCenter(durationMs: Long = 250L) {
        animateDiscreteZoom(zoomAnimationAnchor(), durationMs)
    }

    /**
     * A pinch gesture takes over the zoom display (design D3: gesture and animation never run simultaneously) —
     * park the animation at its current scale and fold it into the gesture base (single displayed-scale model).
     */
    fun freezeZoomAnimationForGesture() {
        if (zoomAnim.active) {
            zoomAnim.finish(System.currentTimeMillis())
            states.zoomAnimScale.value = zoomAnim.currentScale(System.currentTimeMillis())
            Log.d(
                MAP_CANVAS_SCREEN_TAG,
                "smooth-zoom: gesture takes over, frozen scale=${states.zoomAnimScale.value} " +
                    "anchor=${states.zoomAnchor.value}"
            )
        }
        if (states.zoomAnimScale.value != 1f) {
            states.gestureBaseScale.value = states.zoomAnimScale.value
            states.zoomAnimScale.value = 1f
            states.gestureZoom.value = states.gestureBaseScale.value
            Log.d(
                MAP_CANVAS_SCREEN_TAG,
                "smooth-zoom: fold frozen display scale into gesture base=${states.gestureBaseScale.value}"
            )
        }
    }

    /**
     * The frame in hand as the pan rules see it: the frame the UI actually displays (emitted bitmap dimensions +
     * emitted viewport), never the renderer's private front buffer — the applied offset and the renderer's coverage
     * predicate must describe one frame (spec: canvas-overrun — Coverage and display never disagree into a
     * freeze).
     */
    fun panFrame(): PanWindowRules.Frame? {
        val s = viewModel.uiState.value
        val vp = s.renderViewport ?: return null
        val bitmap = s.renderedBitmap ?: return null
        return PanWindowRules.Frame(
            vp.lat, vp.lon, vp.mag, vp.angle, bitmap.width, bitmap.height
        )
    }

    /**
     * The pan display window's offset for the frame in hand, or null when there is no usable frame to shift (no
     * displayed frame yet, or a frame without an overrun margin). Same inputs and helper as the per-frame
     * derivation, so the gesture's clamp decision and the applied offset agree (spec: canvas-overrun — Offset and
     * frame stay consistent).
     */
    fun panWindowOffset(): OverrunWindow.DisplayOffset? {
        val frame = panFrame() ?: return null
        return PanWindowRules.offsetFor(
            states.panDisplayLat.value, states.panDisplayLon.value, frame,
            canvasSize.width, canvasSize.height,
            context.resources.displayMetrics.densityDpi.toDouble()
        )
    }

    /** Commit the displayed (panned) center — the persisted viewport follows it. */
    fun commitPanCenter() {
        if (states.panDisplayLat.value.isNaN() || states.panDisplayLon.value.isNaN()) return
        viewModel.updateCenter(states.panDisplayLat.value, states.panDisplayLon.value)
    }

    /**
     * Re-center the frame on the displayed center when the pan window cannot follow the finger any further (spec:
     * canvas-overrun — Large pan triggers full re-render). A missing/saturated window means the frame in hand
     * cannot serve the pan, so a render is needed. [force] requests it regardless of the clamp (gesture
     * hand-over); the throttle keeps a fast drag from queueing renders faster than they complete.
     */
    fun requestPanRecenter(force: Boolean = false) {
        val window = panWindowOffset()
        if (window != null && !force && !window.clamped) return
        val now = System.currentTimeMillis()
        if (now - states.lastPanRenderRequestMs.value < PAN_RENDER_REQUEST_THROTTLE_MS) return
        states.lastPanRenderRequestMs.value = now
        // Bounded diagnostics (spec: render-performance — at most one gated line per gesture plus one per
        // unservable-window rejection): a rejected window is the state that used to be invisible in logcat, and
        // the throttle collapses the remaining touch events into it instead of logging per event.
        if (PAN_DIAGNOSTICS_ENABLED && window == null) {
            Log.d(
                MAP_CANVAS_SCREEN_TAG,
                "pan: no usable frame window, render requested mag=" +
                    viewModel.uiState.value.viewport.magnification
            )
        }
        commitPanCenter()
        viewModel.renderMap()
    }
}
