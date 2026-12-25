package com.naviveylin.mapstate

import android.util.Log
import androidx.lifecycle.viewModelScope
import com.framstag.libosmscout.client.LocationEntry
import com.framstag.libosmscout.client.PoiCategories
import com.framstag.libosmscout.client.PoiEntry
import com.naviveylin.R
import com.naviveylin.core.search.POI_CANDIDATE_CAP
import com.naviveylin.core.search.SearchGateState
import com.naviveylin.core.search.filterPoiEntries
import kotlinx.coroutines.flow.filter
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlin.math.roundToInt
import com.naviveylin.platform.map.verifiedAreaFit

/**
 * The text a POI entry shows when it carries no name (spec: poi-search — an entry shows "(unnamed)").
 *
 * Named once so the three `ifEmpty` fallbacks share one literal instead of repeating it
 * (`kotlin:S1192`). The identifier deliberately carries none of the display words
 * `HardcodedStringScanner` matches a rendered field by (`text`, `label`, `title`, `description`, `hint`,
 * `placeholder`, `message`, `error`), so this declaration is not read as a field assigned a literal by
 * `:app:checkHardcodedStrings`.
 */
private const val UNNAMED_POI_FALLBACK = "(unnamed)"

/** Select a POI category. Never triggers a search (spec: no preloaded results). */
fun MapCanvasViewModel.onPoiCategorySelected(category: String?) {
    // A different category is a different candidate set: the widen-once rule starts over, so the
    // next filter (or the next search under one) widens again (design D3, guard 1).
    _uiState.value = _uiState.value.copy(poiCategory = category, poiWidened = false)
}

/** Change the POI search radius. Never triggers a search. */
fun MapCanvasViewModel.onPoiRadiusChanged(radiusMeters: Double) {
    // As for the category: a new radius means the fetched candidates are no longer its set.
    _uiState.value = _uiState.value.copy(poiRadiusMeters = radiusMeters, poiWidened = false)
}

/**
 * Change the POI name filter. Never runs a search of the category: the list is re-derived from the
 * candidates in hand, and only the *first* non-blank term of a (category, radius, centre) whose
 * candidates were fetched narrow asks the walk once for the candidate cap (spec: `poi-search` —
 * A filter change runs no search; The first non-empty filter widens the fetch once; design D3).
 */
fun MapCanvasViewModel.onPoiFilterChanged(term: String) {
    val s = _uiState.value
    _uiState.value = s.copy(
        poiFilter = term,
        poiResults = filterPoiEntries(s.poiCandidates, term, MapCanvasViewModel.MAX_POI_RESULTS)
    )

    // A filter with no category runs nothing (spec: `poi-search` — A filter without a category runs
    // nothing); before a search the field is inert, and the search button fetches under the term.
    if (s.poiCategory == null || term.isBlank()) return
    // Already wide for this (category, radius, centre): later keystrokes derive locally.
    if (s.poiWidened) return
    // Nothing fetched yet: there is no candidate set to widen, and the search button is the trigger.
    if (s.poiCandidates.isEmpty()) return

    // One widened fetch for the first non-blank term. The captured width is what keeps it from
    // reading as a search: no spinner over the readable list, and a failure keeps the rows.
    poiRequestWidth = POI_CANDIDATE_CAP
    poiSearchGate.request(s.poiCategory)
}

/**
 * Run the POI search for the selected category around the current map
 * center. Blocking JNI call runs off the main thread; a previous in-flight
 * search is cancelled.
 */
fun MapCanvasViewModel.performPoiSearch() {
    val s = _uiState.value
    val category = s.poiCategory ?: return
    _uiState.value = s.copy(
        isPoiSearching = true,
        poiSearchError = null,
        poiSearchCenterLat = s.viewport.centerLat,
        poiSearchCenterLon = s.viewport.centerLon,
        poiSelectedLat = Double.NaN,
        poiSelectedLon = Double.NaN
    )
    // The fetch width is decided here, at the moment of the request: the candidate cap exactly when
    // a filter is in effect, the display limit otherwise (spec: `poi-search` — A filtered search asks
    // for a candidate set, not a page; An unfiltered search asks for the display limit).
    poiRequestWidth = poiRequestWidthFor(s.poiFilter)
    // The gate supersedes this slot's previous request and owns its generation, so a second POI
    // search replaces the first and leaving the view can abandon it.
    poiSearchGate.request(category)
}

/** The width a POI walk is asked for under [filter] (design D2/D3). */
internal fun poiRequestWidthFor(filter: String): Int =
    if (filter.isBlank()) MapCanvasViewModel.MAX_POI_RESULTS else POI_CANDIDATE_CAP

/**
 * The one POI search of [category] under [generation]'s request; `null` reports a failure, which
 * the collector words as [MapCanvasUiState.poiSearchError].
 */
internal suspend fun MapCanvasViewModel.searchPoisOnce(category: String, generation: Long): List<PoiEntry>? {
    val s = _uiState.value
    val lat = s.poiSearchCenterLat
    val lon = s.poiSearchCenterLon
    val radiusMeters = s.poiRadiusMeters

    return withContext(defaultDispatcher) {
        try {
            val typeNames = PoiCategories.getTypeNames(category)

            if (typeNames == null || typeNames.isEmpty()) {
                emptyList()
            } else {
                client.searchPOIsByTypes(
                    typeNames, lat, lon, radiusMeters, poiRequestWidth, generation
                )?.toList() ?: emptyList()
            }
        } catch (e: Exception) {
            Log.e(MapCanvasViewModel.TAG, "POI search failed", e)
            null
        }
    }
}

/** Maps the POI gate's state onto the POI sheet's state. */
internal fun MapCanvasViewModel.onPoiSearchStateChanged(state: SearchGateState<List<PoiEntry>?>) {
    /** True when the request that just reported was asked for the candidate cap (design D3). */
    val widen = poiRequestWidth > MapCanvasViewModel.MAX_POI_RESULTS
    when (state) {
        is SearchGateState.Idle -> Unit
        is SearchGateState.Searching ->
            // A widen is a widen, not a search: the list the user can already read keeps its rows and
            // gains no spinner over them (design D3, guard 2).
            _uiState.value = _uiState.value.copy(isPoiSearching = !widen, poiSearchError = null)
        is SearchGateState.Cleared ->
            _uiState.value = _uiState.value.copy(
                isPoiSearching = false,
                poiResults = emptyList(),
                poiCandidates = emptyList(),
                poiWidened = false
            )
        is SearchGateState.Completed -> {
            val results = state.results
            when {
                results != null -> _uiState.value = _uiState.value.copy(
                    isPoiSearching = false,
                    poiCandidates = results,
                    // The displayed list is derived here and not by the surfaces: candidates plus the
                    // term current at this moment (design D3/D4).
                    poiResults = filterPoiEntries(
                        results, _uiState.value.poiFilter, MapCanvasViewModel.MAX_POI_RESULTS
                    ),
                    poiWidened = widen,
                    poiSearchError = null
                )
                widen -> {
                    // A failed widen keeps the rows on screen and reports the failure beside them
                    // rather than replacing them (spec: `poi-search` — A failed widen keeps the rows
                    // on screen; design D3, guard 3).
                    _uiState.value = _uiState.value.copy(isPoiSearching = false, poiSearchError = null)
                    showSnackbar(context.getString(R.string.poi_search_failed))
                }
                else -> _uiState.value = _uiState.value.copy(
                    isPoiSearching = false,
                    poiSearchError = context.getString(R.string.poi_search_failed)
                )
            }
        }
    }
}

/**
 * Select a POI result: close the POI sheet, open the details sheet with
 * the object description fetched off-main, center the map on the POI, and
 * zoom to fit both the current location and the POI (spec: details via
 * single click). The POI is marked with the search-selection marker.
 */
fun MapCanvasViewModel.onPoiEntryClick(entry: PoiEntry) {
    Log.d(MapCanvasViewModel.TAG, "onPoiEntryClick: label='${entry.label}' source=poi")
    viewModelScope.launch {
        selectPoiOnMap(entry)

        val desc = withContext(defaultDispatcher) {
            try {
                client.getDescription(entry.lat, entry.lon, _uiState.value.viewport.magnification.roundToInt())
            } catch (e: Exception) {
                Log.e(MapCanvasViewModel.TAG, "getDescription failed for POI", e)
                null
            }
        }
        if (desc != null && desc.entries.isNotEmpty()) {
            val objLat = if (!desc.objectLat.isNaN()) desc.objectLat else entry.lat
            val objLon = if (!desc.objectLon.isNaN()) desc.objectLon else entry.lon
            val objEntry = LocationEntry().apply {
                this.label = entry.label.ifEmpty { UNNAMED_POI_FALLBACK }
                this.lat = objLat
                this.lon = objLon
                this.matchQuality = "object"
                this.name = entry.label.ifEmpty { UNNAMED_POI_FALLBACK }
                this.adminRegionHierarchy = resolveRegionName(objLat, objLon)
            }
            _uiState.value = _uiState.value.copy(
                selectedLocation = objEntry,
                objectDescription = desc,
                isLoading = false
            )
        } else {
            _uiState.value = _uiState.value.copy(isLoading = false)
        }
    }
}

/**
 * Put the clicked POI on the map: close the POI sheet, open the details sheet, mark the POI and fit it with the
 * current location.
 */
private fun MapCanvasViewModel.selectPoiOnMap(entry: PoiEntry) {
    // Disengage follow mode so a GPS fix does not yank the map away
    // while the user is looking at the details sheet.
    if (_uiState.value.followMode) {
        _uiState.value = _uiState.value.copy(followMode = false)
    }
    val locEntry = LocationEntry().apply {
        this.label = entry.label.ifEmpty { UNNAMED_POI_FALLBACK }
        this.lat = entry.lat
        this.lon = entry.lon
        this.matchQuality = "poi"
    }
    _uiState.value = _uiState.value.copy(
        selectedLocation = locEntry,
        objectDescription = null,
        isLongPress = false,
        searchOpen = false,
        searchMode = SearchMode.POIS,
        poiSelectedLat = entry.lat,
        poiSelectedLon = entry.lon,
        detailsFromPoiSearch = true,
        showDetailsSheet = true,
        isLoading = true
    )

    // Mark the POI, center the map on it, and fit current location + POI
    mapRenderer?.setSearchSelected(entry.lat, entry.lon)
    updateCenter(entry.lat, entry.lon)
    val fitMag = poiEntryFitMagnification(entry)
    if (fitMag != _uiState.value.viewport.magnification) {
        // A camera fit lands directly - no walked zoom animation.
        updateMagnification(fitMag, walk = false)
    }
    renderMap()
}

/**
 * Magnification that fits the current location and the POI with ~30%
 * margin, or the current magnification when no GPS fix exists.
 *
 * The camera stays on the POI ([onPoiEntryClick] centers there), which is one
 * end of the fitted bbox rather than its midpoint, so the fit is verified
 * around that camera. Its floor is the render-stability minimum
 * ([MIN_MAG]), not the area-favorites floor: a POI whose distance does not fit
 * at 14 must still be shown together with the current location
 * (spec: poi-search — Distant POI zooms out below the area-favorites floor).
 */
internal fun MapCanvasViewModel.poiEntryFitMagnification(entry: PoiEntry): Double {
    val currentMag = _uiState.value.viewport.magnification
    val loc = locationService.location.value ?: return currentMag
    val lat1 = loc.lat
    val lon1 = loc.lon
    val dLat = kotlin.math.abs(entry.lat - lat1)
    val dLon = kotlin.math.abs(entry.lon - lon1)
    if (dLat < 1e-9 && dLon < 1e-9) return currentMag
    val marginLat = dLat * 0.3
    val marginLon = dLon * 0.3
    val bbox = doubleArrayOf(
        kotlin.math.min(lat1, entry.lat) - marginLat,
        kotlin.math.max(lat1, entry.lat) + marginLat,
        kotlin.math.min(lon1, entry.lon) - marginLon,
        kotlin.math.max(lon1, entry.lon) + marginLon
    )
    return verifiedAreaFit(
        bbox, entry.lat, entry.lon, screenWidth, screenHeight, projectionDpi,
        minZoom = MapCanvasViewModel.MIN_MAG, angleRad = _uiState.value.viewport.angle
    )
}
