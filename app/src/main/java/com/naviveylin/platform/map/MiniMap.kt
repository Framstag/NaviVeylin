package com.naviveylin.platform.map

import android.graphics.Bitmap
import android.util.Log
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Remove
import androidx.compose.material3.FilledTonalIconButton
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import com.framstag.libosmscout.client.OSMScoutClient
import com.naviveylin.R
import com.naviveylin.core.geometry.GpsMarkerPalette
import com.naviveylin.core.geometry.ProjectionUtils
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import com.naviveylin.mapstate.MapCanvasViewModel
import com.naviveylin.mapoverlay.CompassButton

/**
 * Reusable interactive mini map widget (spec: mini-map).
 *
 * Renders its own independent, north-aligned map viewport centered on
 * [lat]/[lon] with small zoom buttons, single-finger panning, and an object
 * marker at the given location. Panning/zooming never affects the main map.
 *
 * Owns its rendering lifecycle: a dedicated [MapRenderer] + coroutine scope
 * created here and shut down when the widget leaves composition, so any screen
 * can embed it by supplying an object location and initial magnification.
 *
 * @param client shared OSMScoutClient (renders serialize on its dbThread)
 * @param lat object latitude (marker + initial center)
 * @param lon object longitude (marker + initial center)
 * @param initialMag initial magnification, clamped to the app range [MIN_MAG, MAX_MAG]
 * @param isDarkPresentation resolved dark presentation (the dark-mode preference resolved with its
 *   environment signal — never `isSystemInDarkTheme()`, see [CompassButton]): the current-position
 *   marker's palette branches on it (spec: mini-map — "Current-position marker palette and
 *   distinctness"), and the widget's map bitmap must follow the same value
 * @param additionalMarkers extra object locations drawn as secondary pins
 *   (spec: mini-map Multiple object markers)
 * @param selectedMarker an additional marker to highlight distinctly (e.g.
 *   the user-selected POI result)
 * @param currentPosition optional current location drawn as a blue dot with a
 *   soft accuracy halo; nothing is drawn when null (spec: mini-map Optional
 *   current-position marker)
 * @param onViewportChanged optional callback fired after every viewport change
 *   (initial render, pan, zoom) with the widget's center/magnification
 * @param onStyleLoadFailure optional sink for the message of a rejected stylesheet-variant reload
 *   (spec: map-styles — "Style flag change fails"). The report itself is written to the diagnostics
 *   log by `MapStyleLoadReporter` whether or not a sink is given; a surface that shows messages
 *   passes one, so the user learns that the widget's bitmap is still the other variant.
 */
@Composable
fun MiniMap(
    client: OSMScoutClient,
    lat: Double,
    lon: Double,
    initialMag: Double,
    isDarkPresentation: Boolean,
    modifier: Modifier = Modifier,
    additionalMarkers: List<Pair<Double, Double>> = emptyList(),
    selectedMarker: Pair<Double, Double>? = null,
    currentPosition: Pair<Double, Double>? = null,
    onViewportChanged: ((lat: Double, lon: Double, mag: Double) -> Unit)? = null,
    onStyleLoadFailure: ((String) -> Unit)? = null
) {
    val context = LocalContext.current
    val densityDpi = context.resources.displayMetrics.densityDpi.toDouble()
    val surfaceColor = MaterialTheme.colorScheme.surface
    val markerColor = MaterialTheme.colorScheme.primary
    val additionalMarkerColor = MaterialTheme.colorScheme.secondary
    val selectedMarkerColor = MaterialTheme.colorScheme.tertiary

    // Own renderer + scope; never touches the main map's renderer/viewport.
    val renderer = remember(client) {
        val scope = CoroutineScope(SupervisorJob() + Dispatchers.Default)
        MapRenderer(client, densityDpi, scope)
    }

    DisposableEffect(renderer) {
        onDispose {
            renderer.shutdown()
        }
    }

    var canvasSize by remember { mutableStateOf(IntSize.Zero) }

    // The bitmap follows the resolved presentation (spec: mini-map — "The mini map renders the
    // resolved presentation's stylesheet variant"; guidelines/MapStyling.md §15). The push goes
    // through the shared applier, so this widget is the same value-keyed writer as the main map:
    // a client that already carries the value costs no native call and no stylesheet reload. It is
    // made before the size/location effect below requests the first frame, and the widget's own
    // native-call order is what `darkPresentationPushesTheDarkDaylightFlag` asserts.
    //
    // The *re-render* is this widget's own fact, not the push's outcome: on a presentation flip the
    // main map usually pushes first, so the applier answers UNCHANGED here — and this widget's tile
    // cache and front buffer are still its own to invalidate. It follows the variant the client
    // actually carries (`applied`), so a rejected reload cannot mark the other variant as drawn.
    var renderedDark by remember(renderer) { mutableStateOf(isDarkPresentation) }
    var appliedDark by remember(renderer) { mutableStateOf(isDarkPresentation) }
    LaunchedEffect(renderer, isDarkPresentation) {
        val hadFrame = renderer.frameFlow.value.bitmap != null
        when (MapDaylightApplier.push(client, isDarkPresentation)) {
            MapDaylightPush.UNCHANGED, MapDaylightPush.APPLIED, MapDaylightPush.ERROR -> Unit
            // A rejected variant load is this widget's load path too (guidelines/MapStyling.md
            // §15a — every load path reports once; spec: map-styles — "Style flag change fails").
            MapDaylightPush.FAILED ->
                rejectedVariantMessage(context, client)?.let { message ->
                    if (onStyleLoadFailure != null) onStyleLoadFailure(message)
                    else Log.w("MiniMap", message)
                }
        }
        // The palette follows the variant the client carries, not the one that was requested
        // (guidelines/UI.md §9): after a rejected reload the two differ. The re-render compares the
        // *requested* value, because that is the value this effect was restarted for; the variant the
        // bitmap ends up in is the client's, and a rejected reload leaves both unchanged.
        appliedDark = MapDaylightApplier.applied(client) ?: isDarkPresentation
        if (renderedDark != isDarkPresentation) {
            renderedDark = isDarkPresentation
            if (hadFrame) renderer.invalidateStyle()
        }
    }

    // Size change or new object location → (re)render. North-locked: angle 0.
    LaunchedEffect(canvasSize, lat, lon, initialMag) {
        if (canvasSize.width > 0 && canvasSize.height > 0) {
            renderer.screenWidth = canvasSize.width
            renderer.screenHeight = canvasSize.height
            renderer.requestRender(
                lat.coerceIn(-90.0, 90.0), lon,
                initialMag.coerceIn(MapCanvasViewModel.MIN_MAG, MapCanvasViewModel.MAX_MAG),
                0.0
            )
            onViewportChanged?.invoke(renderer.currentLat, renderer.currentLon, renderer.currentMag)
        }
    }

    val frame by renderer.frameFlow.collectAsState()
    val viewport by renderer.currentViewportFlow.collectAsState()

    val markerRadiusPx = with(LocalDensity.current) { 9.dp.toPx() }

    Box(modifier = modifier) {
        Canvas(
            modifier = Modifier
                .fillMaxSize()
                .testTag("MiniMapCanvas")
                .onSizeChanged { canvasSize = it }
                .pointerInput(renderer, canvasSize) {
                    detectDragGestures { change, dragAmount ->
                        change.consume()
                        val w = canvasSize.width.toDouble()
                        val h = canvasSize.height.toDouble()
                        if (w <= 0.0 || h <= 0.0) return@detectDragGestures
                        val mag = renderer.currentMag
                        val (newLat, newLon) = ProjectionUtils.dragDeltaToNewCenter(
                            dragAmount.x.toDouble(), dragAmount.y.toDouble(),
                            mag,
                            w, h,
                            renderer.currentLat, renderer.currentLon,
                            densityDpi
                        )
                        renderer.requestRender(newLat, newLon, mag, 0.0)
                        onViewportChanged?.invoke(renderer.currentLat, renderer.currentLon, renderer.currentMag)
                    }
                }
        ) {
            drawRect(color = surfaceColor)
            drawFrameBitmap(frame.bitmap)
            drawMiniMapMarkers(
                lat = lat,
                lon = lon,
                additionalMarkers = additionalMarkers,
                selectedMarker = selectedMarker,
                currentPosition = currentPosition,
                viewport = viewport,
                densityDpi = densityDpi,
                markerRadiusPx = markerRadiusPx,
                appliedDark = appliedDark,
                markerColor = markerColor,
                additionalMarkerColor = additionalMarkerColor,
                selectedMarkerColor = selectedMarkerColor
            )
        }

        // Small zoom controls, bottom-right of the widget.
        Column(
            modifier = Modifier
                .align(Alignment.BottomEnd)
                .padding(8.dp),
            horizontalAlignment = Alignment.End
        ) {
            FilledTonalIconButton(
                onClick = {
                    val mag = renderer.currentMag
                    val newMag = (mag + 1).coerceAtMost(MapCanvasViewModel.MAX_MAG)
                    if (newMag != mag) {
                        renderer.requestRender(renderer.currentLat, renderer.currentLon, newMag, 0.0)
                        onViewportChanged?.invoke(renderer.currentLat, renderer.currentLon, renderer.currentMag)
                    }
                },
                modifier = Modifier.size(32.dp)
            ) {
                Icon(
                    imageVector = Icons.Default.Add,
                    contentDescription = stringResource(R.string.zoom_in),
                    modifier = Modifier.size(18.dp)
                )
            }
            Spacer(modifier = Modifier.height(4.dp))
            FilledTonalIconButton(
                onClick = {
                    val mag = renderer.currentMag
                    val newMag = (mag - 1).coerceAtLeast(MapCanvasViewModel.MIN_MAG)
                    if (newMag != mag) {
                        renderer.requestRender(renderer.currentLat, renderer.currentLon, newMag, 0.0)
                        onViewportChanged?.invoke(renderer.currentLat, renderer.currentLon, renderer.currentMag)
                    }
                },
                modifier = Modifier.size(32.dp)
            ) {
                Icon(
                    imageVector = Icons.Default.Remove,
                    contentDescription = stringResource(R.string.zoom_out),
                    modifier = Modifier.size(18.dp)
                )
            }
        }
    }
}

/**
 * Draw the frame, scaled to fill the canvas exactly (the same rule the main map uses).
 *
 * @param bitmap the frame to draw, or null when the widget has none yet
 */
private fun DrawScope.drawFrameBitmap(bitmap: Bitmap?) {
    if (bitmap == null) return
    val scale = (size.width / bitmap.width.toFloat())
        .coerceAtLeast(size.height / bitmap.height.toFloat())
    val w = (bitmap.width * scale).toInt()
    val h = (bitmap.height * scale).toInt()
    drawImage(
        image = bitmap.asImageBitmap(),
        dstOffset = IntOffset(((size.width - w) / 2f).toInt(), ((size.height - h) / 2f).toInt()),
        dstSize = IntSize(w, h)
    )
}

/**
 * Draw the widget's three marker kinds — the object, the other results and the current position — each hidden
 * when it is panned or zoomed out of the visible area.
 */
private fun DrawScope.drawMiniMapMarkers(
    lat: Double,
    lon: Double,
    additionalMarkers: List<Pair<Double, Double>>,
    selectedMarker: Pair<Double, Double>?,
    currentPosition: Pair<Double, Double>?,
    viewport: MapRenderer.RenderViewport,
    densityDpi: Double,
    markerRadiusPx: Float,
    appliedDark: Boolean,
    markerColor: Color,
    additionalMarkerColor: Color,
    selectedMarkerColor: Color
) {
    // Primary object marker: anchored to the object's geographic position, hidden when panned/zoomed out of
    // the visible area.
    val (sx, sy) = miniMapScreenPosition(lat, lon, viewport, densityDpi)
    if (miniMapInView(sx, sy, size)) {
        drawMarkerPin(sx, sy, markerRadiusPx, markerColor)
    }

    // Additional object markers (e.g. all POI search results), drawn slightly smaller; the selected one uses
    // a distinct color.
    additionalMarkers.forEach { (markerLat, markerLon) ->
        val (mx, my) = miniMapScreenPosition(markerLat, markerLon, viewport, densityDpi)
        if (!miniMapInView(mx, my, size)) return@forEach
        if (isSelectedMarker(selectedMarker, markerLat, markerLon)) {
            drawMarkerPin(mx, my, markerRadiusPx, selectedMarkerColor)
        } else {
            drawMarkerPin(mx, my, markerRadiusPx * 0.8f, additionalMarkerColor)
        }
    }

    // Current-position marker: blue dot with a soft accuracy halo.
    currentPosition?.let { (clat, clon) ->
        val (gx, gy) = miniMapScreenPosition(clat, clon, viewport, densityDpi)
        if (miniMapInView(gx, gy, size)) {
            drawCurrentPositionMarker(
                center = Offset(gx.toFloat(), gy.toFloat()),
                markerRadiusPx = markerRadiusPx,
                colors = miniMapMarkerColors(appliedDark)
            )
        }
    }
}

/** @return the canvas pixel position of a geographic point at the widget's viewport */
private fun DrawScope.miniMapScreenPosition(
    lat: Double,
    lon: Double,
    viewport: MapRenderer.RenderViewport,
    densityDpi: Double
): Pair<Double, Double> = ProjectionUtils.geoToScreen(
    lat, lon,
    size.width.toInt(), size.height.toInt(),
    viewport.mag, viewport.lat, viewport.lon,
    densityDpi
)

/** @return whether a canvas pixel position is inside the widget's drawn area */
private fun miniMapInView(px: Double, py: Double, size: Size): Boolean =
    px >= 0.0 && px <= size.width && py >= 0.0 && py <= size.height

/** @return whether this additional marker is the selected one */
private fun isSelectedMarker(selectedMarker: Pair<Double, Double>?, lat: Double, lon: Double): Boolean =
    selectedMarker != null && selectedMarker.first == lat && selectedMarker.second == lon

/**
 * The shared pin: colored head with a pointing tip and a white inner dot, anchored to the marker's geographic
 * position.
 */
private fun DrawScope.drawMarkerPin(px: Double, py: Double, radius: Float, color: Color) {
    drawCircle(
        color = color,
        radius = radius,
        center = Offset(px.toFloat(), (py - radius).toFloat())
    )
    val tip = Path().apply {
        moveTo((px - radius).toFloat(), (py - radius).toFloat())
        lineTo((px + radius).toFloat(), (py - radius).toFloat())
        lineTo(px.toFloat(), (py + radius).toFloat())
        close()
    }
    drawPath(path = tip, color = color)
    drawCircle(
        color = Color.White,
        radius = radius * 0.45f,
        center = Offset(px.toFloat(), (py - radius).toFloat())
    )
    drawCircle(
        color = color,
        radius = radius * 0.15f,
        center = Offset(px.toFloat(), (py - radius).toFloat())
    )
}

/**
 * The current-position marker's four colours for one presentation (spec: `mini-map` —
 * "Current-position marker palette and distinctness"): the dot and its inner highlight, the soft halo
 * and the casing ring, all read from the `:core` [GpsMarkerPalette].
 */
internal data class MiniMapMarkerColors(
    val dot: Color,
    val core: Color,
    val halo: Color,
    val casing: Color
)

/**
 * Resolves the current-position marker's palette for the app's resolved dark presentation — the
 * widget's only colour decision, so a test can pin the mapping without a renderer (the widget itself
 * cannot be composed in a test that pins a graphics mode: it loads the JNI stub, see
 * `guidelines/Build.md` §6 and `JniStubSandboxRuleTest`).
 */
internal fun miniMapMarkerColors(isDarkPresentation: Boolean): MiniMapMarkerColors =
    MiniMapMarkerColors(
        dot = Color(GpsMarkerPalette.positionDot(isDarkPresentation)),
        core = Color(GpsMarkerPalette.positionDotCore(isDarkPresentation)),
        halo = Color(GpsMarkerPalette.positionDotHalo(isDarkPresentation)),
        casing = Color(GpsMarkerPalette.positionDotCasing(isDarkPresentation))
    )

/**
 * Draws the current-position marker: the soft halo, the casing ring, the dot and its inner highlight,
 * outer to inner so the dot stays the marker's brightest part. Extracted from the widget's `Canvas` so
 * the drawn colours are measurable in a test that needs no [OSMScoutClient] and no JNI stub.
 */
internal fun DrawScope.drawCurrentPositionMarker(
    center: Offset,
    markerRadiusPx: Float,
    colors: MiniMapMarkerColors
) {
    drawCircle(color = colors.halo, radius = markerRadiusPx * 2f, center = center)
    drawCircle(color = colors.casing, radius = markerRadiusPx * 0.9f, center = center)
    drawCircle(color = colors.dot, radius = markerRadiusPx * 0.7f, center = center)
    drawCircle(color = colors.core, radius = markerRadiusPx * 0.3f, center = center)
}
