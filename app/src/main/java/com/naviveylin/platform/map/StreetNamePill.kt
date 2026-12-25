package com.naviveylin.platform.map

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import com.naviveylin.core.geometry.VehicleAnchorPosition
import com.naviveylin.mapstate.MapMode

/**
 * Bottom-center street-name pill for the phone map in free driving (spec:
 * current-road-info — current road shown when no route is active). Dark pill
 * with the road's "ref name" text, styled like the Auto surface's
 * [com.naviveylin.auto.render.StreetNameLabel]. Blank text draws nothing.
 */
@Composable
fun StreetNamePill(text: String, modifier: Modifier = Modifier) {
    if (text.isBlank()) return
    Box(
        modifier = modifier
            .clip(RoundedCornerShape(10.dp))
            .background(MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.92f))
            .padding(horizontal = 16.dp, vertical = 8.dp)
    ) {
        Text(
            text = text,
            style = MaterialTheme.typography.titleMedium,
            maxLines = 1
        )
    }
}

/**
 * Free-driving street label with row placement (spec:
 * current-road-info — "Street label moves to the top for bottom-row
 * anchors in free driving"): bottom-center pill by default (top row and
 * middle row); top-center in the driving modes when the active follow anchor
 * preset is in the bottom row, so the pill never covers the vehicle marker nor
 * lies in the travel corridor — BROWSE keeps the bottom placement, because it
 * applies no anchor preset at all (spec: map-modes:70)
 * (parity with the Android Auto street-name label — same rows, same
 * behavior). Blank text draws nothing.
 *
 * [onPillInset] reports the measured pill height (padding included); the
 * caller decides whether a bottom inset applies — the pill only needs to
 * reserve map space below the follow anchor when it sits at the bottom
 * (spec: smooth-follow — the overlay insets keep the anchor inside the
 * visible part of the map).
 */
@Composable
fun FreeDrivingStreetPill(
    roadText: String?,
    mode: MapMode,
    anchor: VehicleAnchorPosition,
    onPillInset: (Int) -> Unit = {}
) {
    if (roadText.isNullOrBlank()) return
    val atTop = streetPillAtTop(mode, anchor)
    // Top placement must clear the status bar / front camera on edge-to-edge
    // phones (spec: current-road-info — "Street label clears the status
    // bar/camera area"): status-bar insets are the outer modifier, the 16.dp
    // visual margin sits inside them (mirror of the bottom placement's
    // margin). Bottom placement byte-identical.
    val safeTop = if (atTop) Modifier.statusBarsPadding() else Modifier
    Box(Modifier.fillMaxSize()) {
        StreetNamePill(
            text = roadText,
            modifier = safeTop
                .testTag("free-driving-street-pill")
                .align(if (atTop) Alignment.TopCenter else Alignment.BottomCenter)
                .padding(top = if (atTop) 16.dp else 0.dp, bottom = if (atTop) 0.dp else 16.dp)
                .onSizeChanged { onPillInset(it.height) }
        )
    }
}

/**
 * Row rule for the phone street label (spec: current-road-info — "Street label
 * moves to the top for bottom-row anchors in free driving"): the whole bottom
 * row (`fy == 0.9`, design D6 in `street-name-host-views`) parks the label at
 * the top so it never covers the vehicle marker; the top and middle rows keep
 * the bottom placement. The anchor presets configure the driving modes only
 * (spec: map-modes:70 — "Browse re-center"), so BROWSE keeps the bottom
 * placement whatever preset the free-driving picker holds. The inset the label
 * reserves below the vehicle reads this same answer, so the two cannot
 * disagree.
 */
internal fun streetPillAtTop(mode: MapMode, anchor: VehicleAnchorPosition): Boolean =
    mode != MapMode.BROWSE && anchor.fy == 0.9
