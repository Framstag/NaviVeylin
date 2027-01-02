package com.naviveylin.auto.surface

import android.graphics.Canvas
import android.graphics.Rect
import android.graphics.RectF
import com.naviveylin.auto.render.AutoMapRenderer
import com.naviveylin.auto.render.displayedAngle
import com.naviveylin.auto.render.displayedMag
import com.naviveylin.auto.render.markerDrawObjects
import com.naviveylin.core.geometry.ProjectionUtils
import com.naviveylin.core.guidance.RoutePoiLabel

/** The gap between the anchor and the bottom of the pill on the car surface, in dp. */
internal const val ROUTE_POI_LABEL_GAP_DP = 14f

/** Longest name a pill draws, so a long place name cannot run across the surface. */
internal const val ROUTE_POI_LABEL_MAX_CHARS = 24

/**
 * The reused placement of one pill at [rect], with the name's baseline at [textX]/[textY] — one
 * instance per process, refilled on every frame, so drawing the label allocates no geometry
 * (spec: `route-poi-label` — The car label draws without per-frame allocation).
 */
internal class RoutePoiLabelScratch {
    val rect: RectF = RectF()
    var textX: Float = 0f
    var textY: Float = 0f
}

/** The one scratch instance every car-surface label drawing refills. */
internal val routePoiLabelScratch: RoutePoiLabelScratch = RoutePoiLabelScratch()

/**
 * Places the route POI pill centred above the projected [anchorX]/[anchorY] point, inside the
 * surface's stable band, and returns whether it is drawn at all: `false` when the anchor is no number,
 * leaves the band, or the pill itself would cross its edge — the label hides rather than clamping to an
 * edge (spec: `route-poi-label` — Both variants draw the route POI label on the map; design D5).
 */
internal fun placeRoutePoiLabel(
    scratch: RoutePoiLabelScratch,
    anchorX: Float,
    anchorY: Float,
    textWidth: Float,
    textSize: Float,
    density: Float,
    stable: Rect,
    gapDp: Float = ROUTE_POI_LABEL_GAP_DP
): Boolean {
    if (anchorX.isNaN() || anchorY.isNaN()) return false
    if (!stable.contains(anchorX.toInt(), anchorY.toInt())) return false
    val gap = gapDp * density
    val padX = 6f * density
    val padY = 4f * density
    val bottom = anchorY - gap
    val top = bottom - textSize - 2f * padY
    val left = anchorX - textWidth / 2f - padX
    val right = anchorX + textWidth / 2f + padX
    if (left < stable.left || top < stable.top) return false
    if (right > stable.right || bottom > stable.bottom) return false
    scratch.rect.set(left, top, right, bottom)
    scratch.textX = anchorX - textWidth / 2f
    scratch.textY = bottom - padY
    return true
}

/**
 * The place the vehicle is about to pass, drawn name-only on the car surface
 * (spec: `route-poi-label` — Both variants draw the route POI label on the map).
 *
 * The projection is the destination pin's ([ProjectionUtils.viewport] over the displayed map state);
 * the paint, its size, the density and the pill geometry are all reused objects, so the draw path
 * allocates nothing per frame.
 */
internal fun drawRoutePoiLabel(
    renderer: AutoMapRenderer,
    canvas: Canvas,
    width: Int,
    height: Int,
    stable: Rect
) {
    if (!renderer.routePoiLabelVisible) return
    val name = renderer.routePoiLabelName ?: return
    if (name.isBlank()) return

    val (vpLat, vpLon) = renderer.markerViewport()
    val viewport = ProjectionUtils.viewport(
        vpLat, vpLon, renderer.displayedMag(), width, height, renderer.projectionDpi,
        renderer.displayedAngle()
    )
    val (screenX, screenY) = viewport.geoToScreenRotated(renderer.routePoiLabelLat, renderer.routePoiLabelLon)
    if (screenX.isNaN() || screenY.isNaN()) return

    val objects = renderer.markerDrawObjects(width, height)
    val textPaint = objects.labelTextPaint
    val text = name.take(ROUTE_POI_LABEL_MAX_CHARS)
    val scratch = routePoiLabelScratch
    val drawn = placeRoutePoiLabel(
        scratch = scratch,
        anchorX = (screenX - renderer.blitOffsetX).toFloat(),
        anchorY = (screenY - renderer.blitOffsetY).toFloat(),
        textWidth = textPaint.measureText(text),
        textSize = textPaint.textSize,
        density = objects.density,
        stable = stable
    )
    if (!drawn) return

    canvas.drawRoundRect(scratch.rect, 4f * objects.density, 4f * objects.density, objects.labelBackgroundPaint)
    canvas.drawText(text, scratch.textX, scratch.textY, textPaint)
}

/** Publishes the label the surface should draw, or `null` to draw none. */
internal fun AutoMapRenderer.setRoutePoiLabel(label: RoutePoiLabel?) {
    if (label == null) {
        routePoiLabelVisible = false
        routePoiLabelName = null
        return
    }
    routePoiLabelName = label.name
    routePoiLabelLat = label.lat
    routePoiLabelLon = label.lon
    routePoiLabelVisible = true
}
