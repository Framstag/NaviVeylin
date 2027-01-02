package com.naviveylin.mapoverlay

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import com.naviveylin.core.guidance.RoutePoiLabel
import com.naviveylin.mapcanvas.MapRenderer
import kotlin.math.roundToInt

/** Test tag of the route POI label layer; present only while a pill is drawn. */
internal const val ROUTE_POI_LABEL_TAG = "RoutePoiLabel"

/** The gap between the anchor and the bottom of the pill, in dp. */
internal const val ROUTE_POI_LABEL_GAP_DP = 14.0

/**
 * Where the phone draws the route POI pill: [anchor] is the POI's projected position in screen pixels
 * and the pill sits centred above it, so the place's own point stays visible under the name
 * (spec: `route-poi-label` — Both variants draw the route POI label on the map).
 *
 * `null` — draw nothing — when the anchor is not a number, when it lies outside the visible [area], or
 * when the pill itself would leave that area (design D5: hide rather than clamp to the edge).
 */
internal fun routePoiLabelPillTopLeft(
    anchor: Offset?,
    pillWidthPx: Float,
    pillHeightPx: Float,
    area: Rect,
    gapPx: Float
): Offset? {
    if (anchor == null) return null
    if (anchor.x.isNaN() || anchor.y.isNaN()) return null
    if (!area.contains(anchor)) return null
    val left = anchor.x - pillWidthPx / 2f
    val top = anchor.y - gapPx - pillHeightPx
    if (left < area.left || top < area.top) return null
    if (left + pillWidthPx > area.right || top + pillHeightPx > area.bottom) return null
    return Offset(left, top)
}

/**
 * The temporary route POI label on the phone map: a name-only, non-interactive pill anchored at the
 * place's published node position, drawn on the same projection path as the GPS marker and hidden when
 * its anchor leaves the visible map area (spec: `route-poi-label` — Both variants draw the route POI
 * label on the map).
 */
@Composable
fun RoutePoiLabelOverlay(
    label: RoutePoiLabel?,
    viewport: MapRenderer.RenderViewport?,
    dpi: Double,
    modifier: Modifier = Modifier
) {
    if (label == null || viewport == null || dpi <= 0.0) return
    if (label.name.isBlank()) return
    val density = LocalDensity.current
    val gapPx = with(density) { ROUTE_POI_LABEL_GAP_DP.dp.toPx() }
    var areaSize by remember { mutableStateOf(IntSize.Zero) }
    var pillSize by remember { mutableStateOf(IntSize.Zero) }
    val anchor = projectMarkerRaw(
        label.lat, label.lon, viewport,
        areaSize.width.toDouble(), areaSize.height.toDouble(), dpi
    )
    val area = Rect(Offset.Zero, Size(areaSize.width.toFloat(), areaSize.height.toFloat()))
    val topLeft = routePoiLabelPillTopLeft(
        anchor = anchor,
        pillWidthPx = pillSize.width.toFloat(),
        pillHeightPx = pillSize.height.toFloat(),
        area = area,
        gapPx = gapPx
    )
    Box(
        modifier = modifier
            .fillMaxSize()
            .onSizeChanged { areaSize = it }
            .testTag(ROUTE_POI_LABEL_TAG)
    ) {
        if (topLeft != null && pillSize.width > 0 && pillSize.height > 0) {
            Box(
                modifier = Modifier
                    .offset { IntOffset(topLeft.x.roundToInt(), topLeft.y.roundToInt()) }
                    .onSizeChanged { pillSize = it }
                    .clip(RoundedCornerShape(10.dp))
                    .background(MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.92f))
                    .padding(horizontal = 12.dp, vertical = 6.dp)
            ) {
                Text(
                    text = label.name,
                    style = MaterialTheme.typography.titleSmall,
                    maxLines = 1
                )
            }
        }
    }
}
