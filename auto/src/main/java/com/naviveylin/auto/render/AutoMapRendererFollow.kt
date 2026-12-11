package com.naviveylin.auto.render

import android.graphics.Bitmap
import android.graphics.BlurMaskFilter
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Shader
import android.view.Surface
import com.framstag.libosmscout.client.FavoriteLocation
import com.framstag.libosmscout.client.OSMScoutClient
import com.naviveylin.core.geometry.FollowDisplayState
import com.naviveylin.core.platform.MapRenderUtil
import com.naviveylin.core.geometry.OverrunWindow
import com.naviveylin.core.geometry.ProjectionUtils
import com.naviveylin.core.platform.RenderBitmapPool
import com.naviveylin.core.geometry.VehicleAnchorPosition
import com.naviveylin.core.geometry.VehicleMarkerGeometry
import com.naviveylin.core.geometry.ResolvedAnchor
import com.naviveylin.core.geometry.anchorCenter
import com.naviveylin.core.geometry.resolveAnchorFraction
import java.util.Locale
import kotlin.math.abs
import kotlin.math.pow
import kotlin.math.roundToInt
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import com.naviveylin.auto.map.PANE_FRACTION


// Follow mode: the diagnostic line, the vehicle anchor and its resolution against the
// host chrome and insets, and the read-only view of the displayed frame the overlays and
// the marker projection see.

/**
 * The follow diagnostic entry: fix speed, the prediction's effective speed, the display
 * offset, the displayed frame's and the pending target's magnification and angle, their
 * deltas, the last commit path and the render/blit counters — the line the on-device
 * recipe (`guidelines/Build.md` §10) greps for the frame-vs-pending evidence.
 *
 * Every number is formatted with [Locale.ROOT] (spec: auto-diagnostics — Diagnostic
 * numbers are locale-independent): on a decimal-comma device locale the default-locale
 * formatter printed `off=3,4,-1,5` and `frameMag=15,00`, a decimal comma that is
 * indistinguishable from the field separator the recipe splits on. No coordinates
 * (spec: auto-diagnostics — Diagnostics carry no coordinates): the identity is
 * magnification, angle deltas, clamped pixels and counters.
 */
internal fun AutoMapRenderer.followDiagnosticLine(nowMs: Long, offset: OverrunWindow.DisplayOffset): String {
    val dbg = followPrediction.debugState(nowMs)
    fun f(format: String, value: Double): String = String.format(Locale.ROOT, format, value)
    return "follow" +
        " spd=" + (if (lastFixSpeedMs.isNaN()) "-" else f("%.1f", lastFixSpeedMs * 3.6)) +
        " eff=" + f("%.1f", dbg.effectiveSpeedMs * 3.6) +
        " dec=" + dbg.decelerating +
        " stp=" + dbg.stopped +
        " off=" + f("%.1f", offset.clampedX) + "," + f("%.1f", offset.clampedY) +
        " clamped=" + offset.clamped +
        " frameMag=" + f("%.2f", overrunMag) +
        " frameAng=" + f("%.3f", overrunAngle) +
        " pendingMag=" + f("%.2f", viewportZoomFraction) +
        " pendingAng=" + f("%.3f", viewportAngle) +
        // Committed-vs-displayed deltas + last-commit path: `dAng` is the pending
        // rotation minus the displayed frame's rotation (normalized), `dMag` the pending
        // minus the displayed magnification, `last` whether the previous commit was
        // blitted or rendered — the on-device ranking of P2/P3 from one line.
        " dAng=" + f("%.3f", angleDeltaRadians(viewportAngle, overrunAngle)) +
        " dMag=" + f("%.3f", viewportZoomFraction - overrunMag) +
        " last=" + (if (lastCommitWasBlit) "blit" else "render") +
        " renders=" + fullRenderCount + " blits=" + blitCount
}

/** Current follow anchor — exposed for tests. */
internal fun AutoMapRenderer.followAnchor(): VehicleAnchorPosition = followAnchor

/**
 * Follow-framing center for a vehicle position: the [anchorCenter] of the
 * position under the current surface size, magnification and rotation, with the
 * preset clamped out of the host's panel region (spec: auto/navigation-view —
 * "Panel clearance via side anchor"; change `anchor-per-surface-visible-area`).
 * The host panel covers [PANE_FRACTION] of the surface width on the leading edge
 * (left in LTR, right in RTL — same convention as [paneOffsetCenter]), so a preset
 * inside that band moves to the nearest free position; every other preset keeps
 * its exact fraction, so the default framing is unchanged. Falls back to the raw
 * position when the surface is not ready.
 *
 * This is [displayedViewport]'s INPUT — the frame's anchor-centred commit — and not a
 * second projection the blit has to agree with: the resolved anchor fraction is read once,
 * by the derivation (spec: auto-smooth-follow — Single resolved anchor in the AA follow
 * blit).
 */
internal fun AutoMapRenderer.anchorCenterFor(lat: Double, lon: Double): Pair<Double, Double> {
    if (surfaceWidth <= 0 || surfaceHeight <= 0) return lat to lon
    val resolved = resolvedFollowAnchor()
    return anchorCenter(
        lat, lon, resolved.fx, resolved.fy,
        viewportZoomFraction, surfaceWidth, surfaceHeight, projectionDpi, viewportAngle
    )
}

/**
 * The car's **displayed viewport** for one frame: the frame viewport shifted by the clamped
 * overrun offset, and the resolved anchor fraction it was derived on (spec:
 * auto-smooth-follow — Single resolved anchor in the AA follow blit).
 *
 * One derivation, read by the blit, the marker's draw offset and the frame's own commit: the
 * resolved anchor fraction is read HERE, once, instead of each site resolving it again (the
 * derivation's singularity, issue #1043). [anchorCenterFor] stays the derivation's input —
 * it produces the frame's anchor-centred commit — and is not a second projection.
 *
 * `centerAnchored` is the browse-mode reading: with no follow anchor the frame centre IS the
 * displayed position, so the fraction is the plain centre, exactly as before.
 */
internal data class DisplayedViewport(
    val anchorFraction: ResolvedAnchor,
    val offset: OverrunWindow.DisplayOffset
)

internal fun AutoMapRenderer.displayedViewport(
    pointLat: Double,
    pointLon: Double,
    frameLat: Double,
    frameLon: Double,
    frameMag: Double,
    frameAngle: Double,
    frameWidth: Int,
    frameHeight: Int,
    surfaceW: Int,
    surfaceH: Int,
    centerAnchored: Boolean = false
): DisplayedViewport {
    val anchor = if (centerAnchored) ResolvedAnchor(0.5, 0.5) else resolvedFollowAnchor()
    return DisplayedViewport(
        anchorFraction = anchor,
        offset = OverrunWindow.shiftPx(
            pointLat, pointLon,
            frameLat, frameLon, frameMag, frameAngle,
            frameWidth, frameHeight, surfaceW, surfaceH, projectionDpi,
            anchor.fx, anchor.fy
        )
    )
}

/** Current host top-inset flag — exposed for tests. */
internal fun AutoMapRenderer.hostTopInset(): Int = hostTopInsetPx

/** Current host-pane side flag — exposed for tests. */
internal fun AutoMapRenderer.hostPaneRtl(): Boolean = hostPaneRtl

/**
 * Resolved follow anchor fraction (host panel + bottom band clamped) —
 * exposed for tests.
 */
internal fun AutoMapRenderer.resolvedFollowAnchor(): ResolvedAnchor {
    val paneInset = (surfaceWidth * PANE_FRACTION).toInt().coerceAtLeast(0)
    return resolveAnchorFraction(
        followAnchor,
        leftPx = if (hostPaneRtl) 0 else paneInset,
        rightPx = if (hostPaneRtl) paneInset else 0,
        bottomPx = hostBottomInsetPx,
        screenW = surfaceWidth,
        screenH = surfaceHeight
    )
}

/**
 * Displayed-frame accessors (spec: gps-location-marker — Marker projects against
 * displayed bitmap viewport; change `overlay-projects-against-displayed-frame`):
 * center, magnification and rotation of the frame currently on the surface, with
 * the pending render target as the fallback before the first frame exists.
 *
 * The frame bookkeeping is published under [surfaceLock] by [fullRender] (commit)
 * and [blitToSurface] (offset), so a reader inside that lock — every canvas draw
 * happens there — sees one whole frame; the fields are @Volatile for readers
 * outside it. Overlays MUST project against these and not against the pending
 * target: the two differ for one render latency after each viewport write.
 */
internal fun AutoMapRenderer.displayedLat(): Double = if (overrunBitmap != null) overrunLat else viewportLat

internal fun AutoMapRenderer.displayedLon(): Double = if (overrunBitmap != null) overrunLon else viewportLon

internal fun AutoMapRenderer.displayedMag(): Double = if (overrunBitmap != null) overrunMag else viewportZoomFraction

internal fun AutoMapRenderer.displayedAngle(): Double = if (overrunBitmap != null) overrunAngle else viewportAngle

// The follow commands a host issues: re-centre on the fix, re-engage follow, and whether
// follow is active. Moved out of AutoMapRenderer.kt whole (item #1301).

    /**
     * Re-center on GPS position and re-engage follow mode.
     *
     * Snaps the display to the fix (same as the phone's re-center: the map
     * renders at the fix and the display re-initializes there).
     */
fun AutoMapRenderer.reCenter() {
        followMode = true
        if (gpsMarkerVisible) {
            val (aLat, aLon) = anchorCenterFor(gpsMarkerLat, gpsMarkerLon)
            viewportLat = aLat
            viewportLon = aLon
            displayLat = gpsMarkerLat
            displayLon = gpsMarkerLon
            emitViewportState()
            blitEligible = true
            requestRender()
        }
    }

    /**
     * Re-engage follow mode WITHOUT snapping the display to the fix.
     *
     * Used by screens that disengage follow transiently (heading-up rotation
     * via [setViewport]) and must not snap back per fix — the extrapolation
     * loop eases the display to the fix instead (same as the phone's
     * per-frame correction). [reCenter] keeps the snap for the user's
     * re-center action.
     *
     * The viewport is anchored on the anchor center of the DISPLAYED position
     * (and emitted), so the commit renders at the point the shown frame already had
     * at the anchor: the commit changes the centre by the display's own advance only,
     * which the overrun blit serves, and neither the map content nor the marker moves
     * at the commit. The re-engage requests that frame itself when none is pending —
     * a pan release (MapPanHandler) or a screen start/resume re-engages without a
     * preceding commit, so relying on one would leave the stale frame on the surface
     * (spec: auto-smooth-follow — A follow re-engage requests the frame it re-anchored).
     * When a commit did already request a frame for the same target, that frame renders
     * the re-anchored target (the target is read at render time) and no second frame is
     * scheduled.
     * Anchoring on the raw fix instead (the previous rule) put the frame
     * `display - fix` px away from where the scene sat and the next blit pulled it
     * back — a ~1 Hz excursion of the extrapolation lead (change
     * `aa-follow-framing-and-zoom-parity`, P1). Before the first display frame the
     * raw fix is the fallback.
     * Unlike [reCenter], the display state is left untouched so the loop's
     * easing continues.
     */
fun AutoMapRenderer.reengageFollow() {
        followMode = true
        if (gpsMarkerVisible) {
            // The follow render target is the anchor center of the DISPLAYED (eased
            // predicted) position — the same point the extrapolation loop advances
            // and blits to — never the raw fix (spec: auto-smooth-follow — Display
            // center extrapolation; change `aa-follow-framing-and-zoom-parity`, P1).
            // Anchoring on the raw fix lands the committed frame (display - fix) px
            // away from where the displayed frame already sat, so the whole scene
            // (map AND marker, which rides the display) jumps by that lead at the
            // commit and the next blit tick pulls it back ~90 ms later: a ~1 Hz
            // excursion of the extrapolation lead (measured 4.3 px mean / 13.1 px max
            // at mag 15-16 over 90 fixes). markerPosition() falls back to the raw fix
            // while no displayed position exists yet.
            val (targetLat, targetLon) = markerPosition()
            val (aLat, aLon) = anchorCenterFor(targetLat, targetLon)
            viewportLat = aLat
            viewportLon = aLon
            emitViewportState()
            // Center-only commit (neither magnification nor rotation changed), so it is
            // blit-eligible like setViewport's pure-center case; the overrun coverage
            // check stays the authority on whether a full render is needed.
            blitEligible = true
            // Guarded: a frame that is already scheduled renders the target the fields
            // hold at render time, so requesting again would add a second frame to the
            // fix path (setViewport requested one microsecond ago). One re-engage, at
            // most one frame.
            if (!pendingRender) requestRender()
        }
    }

    /** Whether follow mode is currently active. */
fun AutoMapRenderer.isFollowMode(): Boolean = followMode

