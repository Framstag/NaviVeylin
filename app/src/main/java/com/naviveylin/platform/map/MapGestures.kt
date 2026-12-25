package com.naviveylin.platform.map

import android.util.Log
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.Modifier
import androidx.compose.ui.composed
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.input.pointer.AwaitPointerEventScope
import androidx.compose.ui.input.pointer.PointerInputChange
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalViewConfiguration
import androidx.compose.ui.platform.ViewConfiguration
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import com.naviveylin.mapstate.onLongPress

private const val TAG = "MapGestures"

/**
 * Minimum accumulated two-finger rotation (radians) before [MapGestureCallbacks.onRotate]
 * fires. Per-event angle deltas on high-refresh-rate devices are far smaller than this
 * (a 90° rotation over 1 s at 120 Hz is ~0.013 rad/event), so a fixed per-event threshold
 * would swallow the whole gesture. Accumulating the raw deltas filters finger jitter —
 * which oscillates around zero and rarely sums past the threshold — while still reporting
 * slow, deliberate rotations.
 */
private const val ROTATION_REPORT_THRESHOLD_RAD = 0.01f

/**
 * Travel (px) a finger must cover before the gesture counts as a drag rather than
 * a tap/long-press. The travel covered up to this threshold is reported with the
 * first pan delta, so the map content below the finger and the finger stay
 * together (spec map-pan-zoom — Touch-based pan).
 */
private const val DRAG_START_THRESHOLD_PX = 12f

/**
 * Callbacks for map canvas touch gestures. All positions are in screen pixels.
 */
interface MapGestureCallbacks {
    /** Single-finger pan delta in screen pixels. */
    fun onPan(dx: Float, dy: Float)

    /** Two-finger centroid pan delta in screen pixels. */
    fun onCentroidPan(dx: Float, dy: Float)

    /** Centroid of the two fingers on every multi-touch event (visual transform pivot). */
    fun onGestureCentroid(centroid: Offset)

    /** Two-finger rotation delta in radians (positive = clockwise on screen). */
    fun onRotate(angleDeltaRadians: Double)

    /** Two-finger zoom: centroid position and distance ratio (>1 = spread apart). */
    fun onZoom(centroid: Offset, zoomFactor: Float)

    /** Long press at the given position. */
    fun onLongPress(position: Offset)

    /** Two taps inside the platform's double-tap window and slop, at the given position. */
    fun onDoubleTap(position: Offset)

    /** Request a re-render (gesture ended or viewport changed). */
    fun onRenderRequested()
}

/**
 * Attaches the map canvas gesture handler: single-finger pan, two-finger
 * pan/rotate/zoom, long press, and double tap. A single pointerInput block handles all
 * gestures to avoid conflicts between competing detectors.
 *
 * The handler only reports raw gesture deltas; projection math (converting
 * deltas to geo changes) is the caller's responsibility via [MapGestureCallbacks].
 *
 * The long-press duration is configuration, never a literal: [longPressTimeoutMs] when the
 * caller configures it, the platform's configured long-press timeout otherwise, and the
 * gesture block is keyed on the resolved value so a change applies to the next gesture
 * (spec: map-long-press-timeout — The long-press timeout is a configuration, not a literal).
 */
fun Modifier.mapGestureHandler(
    callbacks: MapGestureCallbacks,
    longPressTimeoutMs: Long? = null,
): Modifier = composed {
    val currentCallbacks by rememberUpdatedState(callbacks)
    val resolvedLongPressTimeoutMs = longPressTimeoutMs
        ?: LocalViewConfiguration.current.longPressTimeoutMillis
    pointerInput(resolvedLongPressTimeoutMs) {
        // The double-tap pair (spec: smooth-zoom — Double tap zooms one level at the tap
        // point) lives in the pointerInput scope, not in the gesture, because the second tap
        // is the next gesture this block sees.
        val taps = TapTracker()
        awaitEachGesture {
            val down = awaitFirstDown(requireUnconsumed = false)
            val trace = GestureTrace(down, currentCallbacks)

            // Phase 1: Wait for up, drag, or the configured long-press timeout
            val upOrNull = withTimeoutOrNull(resolvedLongPressTimeoutMs) {
                awaitFirstPhase(trace)
            }
            resolveTapOutcome(trace, upOrNull, taps, viewConfiguration, currentCallbacks)

            // Phase 2: If drag started, continue tracking for pan/zoom/rotate
            if (trace.dragActive) {
                awaitDrag(trace, currentCallbacks)
            }
        }
    }
}

/**
 * The per-gesture state one pointerInput block carries between its two phases.
 *
 * A class rather than locals, so the two phases — and the multi-touch and single-finger branches — read as
 * separate rules instead of one 300-line block.
 */
private class GestureTrace(val down: PointerInputChange, private val callbacks: MapGestureCallbacks) {
    val pointerId = down.id
    var dragActive = false
    var lastPointer = down.position

    /** Finger distance when the second finger went down — the reference for the continuous zoom factor. */
    var gestureStartDist = -1f

    /** Accumulated rotation since the last onRotate report (see [ROTATION_REPORT_THRESHOLD_RAD]). */
    var rotationAccumulator = 0f

    /** Whether a two-finger phase is in progress, so a lifted finger re-bases the pan reference. */
    var multiTouchPhase = false

    /**
     * Drag started: report the travel covered so far (down → this event) right away and continue from here. A
     * drag delivered as a single move event would otherwise be swallowed until the next event (a pan that never
     * reaches the map), and holding it back would make the content lag the finger by the threshold (spec
     * map-pan-zoom — Touch-based pan: the reported deltas sum to the finger travel).
     */
    fun beginSingleFingerDrag(change: PointerInputChange) {
        dragActive = true
        callbacks.onPan(
            change.position.x - down.position.x,
            change.position.y - down.position.y
        )
        lastPointer = change.position
    }

    /** Capture the finger distance at the moment the second finger goes down. */
    fun beginPinch(changes: List<PointerInputChange>) {
        dragActive = true
        gestureStartDist = (changes[0].position - changes[1].position).getDistance()
    }

    /** One two-finger event: pan via the centroid, rotate via the finger angle, zoom via the distance. */
    fun handleMultiTouch(changes: List<PointerInputChange>, canvasMaxPx: Float) {
        multiTouchPhase = true
        // Compose sorts changes by pointer id, so c1/c2 are stable across events.
        val c1 = changes[0]
        val c2 = changes[1]
        val centroid = Offset(
            (c1.position.x + c2.position.x) / 2f,
            (c1.position.y + c2.position.y) / 2f
        )
        val prevCentroid = Offset(
            (c1.previousPosition.x + c2.previousPosition.x) / 2f,
            (c1.previousPosition.y + c2.previousPosition.y) / 2f
        )
        callbacks.onGestureCentroid(centroid)

        // Pan via centroid movement (rotation-aware). A pure rotation around the midpoint keeps the centroid
        // fixed.
        val cdx = centroid.x - prevCentroid.x
        val cdy = centroid.y - prevCentroid.y
        if (abs(cdx) > 0.5f || abs(cdy) > 0.5f) {
            Log.d(TAG, "gesture centroidPan c1=" + c1.position + " c2=" + c2.position +
                " prev=" + prevCentroid + " delta=" + cdx + "," + cdy)
            // Reject absurd per-event deltas (a corrupted pointer position would otherwise explode the map
            // center).
            val clampedDx = cdx.coerceIn(-canvasMaxPx, canvasMaxPx)
            val clampedDy = cdy.coerceIn(-canvasMaxPx, canvasMaxPx)
            if (clampedDx != cdx || clampedDy != cdy) {
                Log.w(TAG, "gesture centroidPan delta clamped " + cdx + "," + cdy +
                    " -> " + clampedDx + "," + clampedDy)
            }
            callbacks.onCentroidPan(clampedDx, clampedDy)
        }

        reportRotation(c1, c2)
        reportZoom(c1, c2, centroid)
    }

    /** Rotation: the angle delta between the fingers, accumulated and reported past the threshold. */
    private fun reportRotation(c1: PointerInputChange, c2: PointerInputChange) {
        val prevAngle = atan2(
            c2.previousPosition.y - c1.previousPosition.y,
            c2.previousPosition.x - c1.previousPosition.x
        )
        val currAngle = atan2(
            c2.position.y - c1.position.y,
            c2.position.x - c1.position.x
        )
        var angleDelta = currAngle - prevAngle
        if (angleDelta > PI.toFloat()) angleDelta -= 2f * PI.toFloat()
        if (angleDelta < -PI.toFloat()) angleDelta += 2f * PI.toFloat()

        // Accumulate raw deltas and report only when the accumulated rotation exceeds a small threshold. A
        // per-event threshold would swallow slow rotations on high-refresh-rate devices.
        rotationAccumulator += angleDelta
        if (abs(rotationAccumulator) > ROTATION_REPORT_THRESHOLD_RAD) {
            callbacks.onRotate(rotationAccumulator.toDouble())
            rotationAccumulator = 0f
        }
    }

    /**
     * Zoom: the continuous distance ratio against the gesture start. The caller applies it as a visual
     * transform and commits the magnification change on gesture end. Ignored when the fingers started too close
     * together (unreliable ratio — e.g. emulated pinch pointers appearing at nearly the same point make the
     * ratio explode and the map flicker between zoom levels).
     */
    private fun reportZoom(c1: PointerInputChange, c2: PointerInputChange, centroid: Offset) {
        if (gestureStartDist <= 60f) return
        val zoomFactor = (c1.position - c2.position).getDistance() / gestureStartDist
        if (abs(zoomFactor - 1f) > 0.01f) {
            callbacks.onZoom(centroid, zoomFactor)
        }
    }

    /** One single-finger drag event, re-based when a two-finger phase just ended. */
    fun handleSinglePan(change: PointerInputChange) {
        if (multiTouchPhase) {
            // Coming back from a two-finger phase (one finger lifted): re-base on this event so the first
            // single-finger delta is a real finger move, not the whole gesture travel.
            multiTouchPhase = false
            lastPointer = change.position
        }
        val dx = change.position.x - lastPointer.x
        val dy = change.position.y - lastPointer.y
        lastPointer = change.position

        if (abs(dx) > 0.5f || abs(dy) > 0.5f) {
            callbacks.onPan(dx, dy)
        }
    }
}

/**
 * The double-tap pair (spec: smooth-zoom — Double tap zooms one level at the tap point): the up event time of
 * the last completed single tap, and the down point it started at — the two references the platform's own window
 * and slop are measured from. 0 = no tap waiting for a partner.
 */
private class TapTracker {
    var pendingTapUpMs = 0L
    var pendingTapPos = Offset.Zero
}

/**
 * Phase 1: wait for the finger to lift, for a drag to start, or for a pinch — the long-press timeout runs around
 * this call.
 *
 * @return the up event of a completed tap, or null when the wait ended in a drag or a pinch
 */
private suspend fun AwaitPointerEventScope.awaitFirstPhase(trace: GestureTrace): PointerInputChange? {
    while (true) {
        val event = awaitPointerEvent()
        val change = event.changes.firstOrNull { it.id == trace.pointerId }
            ?: event.changes.firstOrNull() ?: break

        if (!change.pressed) {
            return change
        }

        if ((change.position - trace.down.position).getDistance() > DRAG_START_THRESHOLD_PX) {
            trace.beginSingleFingerDrag(change)
            return null
        }

        // Check for pinch zoom during initial wait
        if (event.changes.size >= 2) {
            trace.beginPinch(event.changes)
            return null
        }

        change.consume()
    }
    return null
}

/**
 * Decide what the first phase ended in: a long press, a drag (not a tap), or a completed tap — which completes
 * the pending pair when it falls inside the platform's own double-tap window and touch slop.
 *
 * Two taps inside the platform's double-tap window and touch slop are one double tap, reported at the point the
 * second one lifted (spec: smooth-zoom — Double tap is the maps second discrete zoom-in input). Both numbers are
 * the platform's, never literals (same rule as the long-press timeout), and both intervals are the platform's
 * own: the timeout is measured from the first taps **up** to the second taps **down**
 * (`ViewConfiguration.getDoubleTapTimeout`), so the second press's own duration cannot eat the window; the slop
 * is measured between the two taps' **down** points, because the first tap may drift up to the slop and still be
 * a tap (review round 1, finding 2).
 */
private fun resolveTapOutcome(
    trace: GestureTrace,
    upOrNull: PointerInputChange?,
    taps: TapTracker,
    viewConfiguration: ViewConfiguration,
    callbacks: MapGestureCallbacks
) {
    if (upOrNull == null && !trace.dragActive) {
        // Timeout expired without drag — long press. A long press consumes the tap it started on, so it never
        // pairs with an earlier tap.
        taps.pendingTapUpMs = 0L
        callbacks.onLongPress(trace.down.position)
        return
    }
    if (trace.dragActive) {
        // A drag or a pinch is not a tap: it cannot complete a pending pair.
        taps.pendingTapUpMs = 0L
        return
    }
    if (upOrNull == null) return

    val withinWindow = taps.pendingTapUpMs != 0L &&
        trace.down.uptimeMillis - taps.pendingTapUpMs <= viewConfiguration.doubleTapTimeoutMillis
    val withinSlop = (trace.down.position - taps.pendingTapPos).getDistance() <= viewConfiguration.touchSlop
    if (withinWindow && withinSlop) {
        taps.pendingTapUpMs = 0L
        callbacks.onDoubleTap(upOrNull.position)
        return
    }
    taps.pendingTapUpMs = upOrNull.uptimeMillis
    taps.pendingTapPos = trace.down.position
}

/** Phase 2: track the drag for pan, zoom and rotation until the finger lifts. */
private suspend fun AwaitPointerEventScope.awaitDrag(
    trace: GestureTrace,
    callbacks: MapGestureCallbacks
) {
    // A multi-touch phase re-bases the single-finger reference (see the single-finger branch): the tracked
    // pointer's delta must be measured from the event the multi-touch phase ended on, never from the down
    // position — otherwise lifting one finger of a pinch teleports the map.
    while (true) {
        val event = awaitPointerEvent()
        val change = event.changes.firstOrNull { it.id == trace.pointerId }
            ?: event.changes.firstOrNull() ?: break

        if (!change.pressed) {
            // Flush any residual rotation below the report threshold so the committed angle matches the
            // fingers' total rotation.
            if (trace.rotationAccumulator != 0f) {
                callbacks.onRotate(trace.rotationAccumulator.toDouble())
            }
            callbacks.onRenderRequested()
            break
        }

        val pressedChanges = event.changes.filter { it.pressed }
        if (pressedChanges.size >= 2) {
            trace.handleMultiTouch(pressedChanges, maxOf(size.width, size.height).toFloat())
        } else {
            trace.handleSinglePan(change)
        }
    }
}
