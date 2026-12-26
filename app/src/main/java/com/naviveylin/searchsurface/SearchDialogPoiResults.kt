package com.naviveylin.searchsurface

import com.naviveylin.platform.map.MiniMap
import com.naviveylin.platform.map.verifiedAreaFit

import com.naviveylin.mapcanvas.MiniMap
import com.naviveylin.mapcanvas.verifiedAreaFit

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import com.framstag.libosmscout.client.OSMScoutClient
import com.framstag.libosmscout.client.PoiCategories
import com.framstag.libosmscout.client.PoiEntry
import com.naviveylin.R
import com.naviveylin.core.search.poiDisplayLabel
import com.naviveylin.core.search.poiTypeLabel
import com.naviveylin.util.formatDistanceKm
import com.naviveylin.mapstate.MapCanvasViewModel

/**
 * Results region: embedded map + result list. Portrait puts the map above the
 * list, landscape puts it to the left (spec: poi-search POI results map
 * embedded in the search sheet). The map is centered on the search center at a
 * magnification fitting the results, current position, and search center.
 */
@Composable
internal fun PoiResultsWithMap(
    client: OSMScoutClient,
    results: List<PoiEntry>,
    centerLat: Double,
    centerLon: Double,
    radiusMeters: Double,
    currentPosition: Pair<Double, Double>?,
    selectedPoi: Pair<Double, Double>?,
    isDarkPresentation: Boolean,
    onEntryClick: (PoiEntry) -> Unit,
    modifier: Modifier = Modifier,
    /** Message sink for a rejected stylesheet-variant reload of the embedded mini map. */
    onStyleLoadFailure: ((String) -> Unit)? = null,
    /** Test hook: force the landscape branch; null uses the real maxWidth > maxHeight check. */
    landscapeOverride: Boolean? = null
) {
    BoxWithConstraints(modifier = modifier) {
        val landscape = landscapeOverride ?: (maxWidth > maxHeight)
        val density = LocalDensity.current
        // DPI the mini map renders at (MiniMap passes it to ProjectionUtils).
        val dpi = LocalContext.current.resources.displayMetrics.densityDpi.toDouble()
        val mapWpx = with(density) { (if (landscape) maxWidth / 2 else maxWidth).toPx() }.toInt()
        val mapHpx = with(density) {
            (if (landscape) maxHeight else minOf(maxHeight * 0.5f, 240.dp)).toPx()
        }.toInt()
        val fitMag = remember(results, centerLat, centerLon, radiusMeters, currentPosition, mapWpx, mapHpx, dpi) {
            poiFitMagnification(results, centerLat, centerLon, currentPosition, radiusMeters, mapWpx, mapHpx, dpi)
        }

        if (landscape) {
            Row(modifier = Modifier.fillMaxSize()) {
                MiniMap(
                    client = client,
                    lat = centerLat,
                    lon = centerLon,
                    initialMag = fitMag,
                    isDarkPresentation = isDarkPresentation,
                    additionalMarkers = results.map { it.lat to it.lon },
                    selectedMarker = selectedPoi,
                    currentPosition = currentPosition,
                    onStyleLoadFailure = onStyleLoadFailure,
                    modifier = Modifier
                        .weight(1f)
                        .padding(end = 8.dp)
                )
                ResultList(
                    results = results,
                    onEntryClick = onEntryClick,
                    modifier = Modifier.weight(1f)
                )
            }
        } else {
            Column(modifier = Modifier.fillMaxSize()) {
                MiniMap(
                    client = client,
                    lat = centerLat,
                    lon = centerLon,
                    initialMag = fitMag,
                    isDarkPresentation = isDarkPresentation,
                    additionalMarkers = results.map { it.lat to it.lon },
                    selectedMarker = selectedPoi,
                    currentPosition = currentPosition,
                    onStyleLoadFailure = onStyleLoadFailure,
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(240.dp)
                        .padding(bottom = 8.dp)
                )
                ResultList(
                    results = results,
                    onEntryClick = onEntryClick,
                    modifier = Modifier
                        .fillMaxWidth()
                        .weight(1f)
                )
            }
        }
    }
}

@Composable
private fun ResultList(
    results: List<PoiEntry>,
    onEntryClick: (PoiEntry) -> Unit,
    modifier: Modifier = Modifier
) {
    LazyColumn(modifier = modifier) {
        items(results) { entry ->
            PoiResultItem(
                entry = entry,
                onClick = { onEntryClick(entry) }
            )
            HorizontalDivider()
        }
    }
}

/**
 * Primary text for a POI result row (spec: poi-search — POI results list):
 * the name with the brand (preferred) or operator in parentheses when it
 * differs; the brand or operator alone when there is no name; "(unnamed)"
 * only when name, operator, and brand are all absent.
 */
@Composable
internal fun PoiResultItem(
    entry: PoiEntry,
    onClick: () -> Unit
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(onClick = onClick)
            .padding(vertical = 12.dp, horizontal = 4.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = poiDisplayLabel(entry),
                style = MaterialTheme.typography.bodyLarge
            )
            Text(
                text = stringResource(
                    R.string.poi_result_format,
                    poiTypeLabel(entry) ?: "",
                    stringResource(R.string.distance_unit_km, formatDistanceKm(entry.distance))
                ),
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
        }
        Text(
            text = stringResource(R.string.distance_unit_km, formatDistanceKm(entry.distance)),
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.padding(start = 8.dp)
        )
    }
}

/**
 * Magnification that fits the search center, all results, and the current
 * position (30% margin) into a [mapW]x[mapH] pixel viewport. Falls back to a
 * radius-derived bounding box when there are no results or everything is at
 * the same point. [dpi] is the display DPI the mini map renders at — the fit
 * zooms against the renderer's ground resolution, not the 96-dpi reference.
 *
 * The result is verified through [verifiedAreaFit] around the search center, so
 * whole-level rounding cannot push a result marker out of the mini map
 * (spec: poi-search — Embedded result map fit never clips a result). The
 * embedded map is centered on [centerLat]/[centerLon] and north-locked
 * (`MiniMap` renders at angle 0), so the verification uses angle 0; the floor is
 * the render-stability minimum, not the area-favorites floor (this map fits a
 * result set, not an object). `internal` rather than file-private so that pure
 * result is unit-testable.
 */
internal fun poiFitMagnification(
    results: List<PoiEntry>,
    centerLat: Double,
    centerLon: Double,
    currentPosition: Pair<Double, Double>?,
    radiusMeters: Double,
    mapW: Int,
    mapH: Int,
    dpi: Double
): Double {
    if (mapW <= 0 || mapH <= 0) return MapCanvasViewModel.MIN_MAG
    if (centerLat.isNaN() || centerLon.isNaN()) return MapCanvasViewModel.MIN_MAG

    val bbox = resultBbox(results, centerLat, centerLon, currentPosition, radiusMeters)
    return verifiedAreaFit(
        bbox, centerLat, centerLon, mapW, mapH, dpi,
        minZoom = MapCanvasViewModel.MIN_MAG
    )
}

/**
 * The box the fit is solved for: the search center, the current position and every result, each grown by
 * the 30 % margin — or a radius-derived box when everything sits at one point.
 */
private fun resultBbox(
    results: List<PoiEntry>,
    centerLat: Double,
    centerLon: Double,
    currentPosition: Pair<Double, Double>?,
    radiusMeters: Double
): DoubleArray {
    val bounds = MutableBbox()
    bounds.extend(centerLat, centerLon)
    currentPosition?.let { bounds.extend(it.first, it.second) }
    results.forEach { bounds.extend(it.lat, it.lon) }
    return bounds.padded(RESULT_BBOX_MARGIN_FRACTION) ?: radiusBbox(centerLat, centerLon, radiusMeters)
}

/** The margin every side of a result box carries, as a fraction of the box's own extent. */
private const val RESULT_BBOX_MARGIN_FRACTION = 0.3

/** A latitude/longitude box grown point by point. */
private class MutableBbox {
    private var minLat = Double.MAX_VALUE
    private var maxLat = -Double.MAX_VALUE
    private var minLon = Double.MAX_VALUE
    private var maxLon = -Double.MAX_VALUE

    /** Grow the box to hold ([lat], [lon]); a coordinate the fix does not have grows nothing. */
    fun extend(lat: Double, lon: Double) {
        if (lat.isNaN() || lon.isNaN()) return
        if (lat < minLat) minLat = lat
        if (lat > maxLat) maxLat = lat
        if (lon < minLon) minLon = lon
        if (lon > maxLon) maxLon = lon
    }

    /**
     * The box as `[minLat, maxLat, minLon, maxLon]`, each side grown by [fraction] of the box's extent, or
     * null when the box holds no extent to grow.
     */
    fun padded(fraction: Double): DoubleArray? {
        val dLat = maxLat - minLat
        val dLon = maxLon - minLon
        if (dLat <= 1e-9 && dLon <= 1e-9) return null
        val marginLat = dLat * fraction
        val marginLon = dLon * fraction
        return doubleArrayOf(
            minLat - marginLat, maxLat + marginLat,
            minLon - marginLon, maxLon + marginLon
        )
    }
}

/** The box a search radius spans around one point. */
private fun radiusBbox(centerLat: Double, centerLon: Double, radiusMeters: Double): DoubleArray {
    val latRad = Math.toRadians(centerLat)
    val dLat = radiusMeters / 111320.0
    val dLon = radiusMeters / (111320.0 * Math.cos(latRad))
    return doubleArrayOf(
        centerLat - dLat, centerLat + dLat,
        centerLon - dLon, centerLon + dLon
    )
}

/** Map a radius in meters to the nearest slider index in [steps]. */
internal fun radiusToIndex(radiusMeters: Double, steps: DoubleArray): Int {
    var best = 0
    var bestDelta = Double.MAX_VALUE
    for (i in steps.indices) {
        val delta = kotlin.math.abs(steps[i] - radiusMeters)
        if (delta < bestDelta) {
            bestDelta = delta
            best = i
        }
    }
    return best
}

/** Display label for a PoiCategories id. */
internal fun categoryLabelRes(id: String): Int = when (id) {
    PoiCategories.HOTELS -> R.string.poi_category_hotels
    PoiCategories.RESTAURANTS -> R.string.poi_category_restaurants
    PoiCategories.GROCERY -> R.string.poi_category_grocery
    PoiCategories.VIEWPOINT -> R.string.poi_category_viewpoint
    PoiCategories.MUSEUM -> R.string.poi_category_museum
    PoiCategories.FUEL -> R.string.poi_category_fuel
    PoiCategories.CHARGING_STATION -> R.string.poi_category_charging_station
    PoiCategories.ATM -> R.string.poi_category_atm
    PoiCategories.TOURISM -> R.string.poi_category_tourism
    PoiCategories.PARKING -> R.string.poi_category_parking
    PoiCategories.POLICE -> R.string.poi_category_police
    PoiCategories.HOSPITAL -> R.string.poi_category_hospital
    PoiCategories.DOCTORS -> R.string.poi_category_doctors
    PoiCategories.PUBLIC_TRANSPORT -> R.string.poi_category_public_transport
    else -> R.string.poi_category_hotels
}
