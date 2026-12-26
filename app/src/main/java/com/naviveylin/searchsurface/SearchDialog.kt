package com.naviveylin.searchsurface

import android.graphics.Bitmap
import androidx.compose.foundation.Image
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material.icons.filled.MyLocation
import androidx.compose.material.icons.filled.Place
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ExposedDropdownMenuBox
import androidx.compose.material3.ExposedDropdownMenuDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.MenuAnchorType
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.SearchBar
import androidx.compose.material3.SearchBarDefaults
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.Slider
import androidx.compose.material3.SuggestionChip
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import com.framstag.libosmscout.client.FavoriteLocation
import com.framstag.libosmscout.client.LocationEntry
import com.framstag.libosmscout.client.OSMScoutClient
import com.framstag.libosmscout.client.PoiCategories
import com.framstag.libosmscout.client.PoiEntry
import com.naviveylin.R
import com.naviveylin.core.platform.ResultMarkings
import com.naviveylin.core.search.MergedSearchResult
import com.naviveylin.core.search.needsResolvedAddress
import com.naviveylin.core.search.rowDetail
import com.naviveylin.core.search.rowTitle
import com.naviveylin.core.search.ResultMarking
import com.naviveylin.core.search.SearchReference
import com.naviveylin.core.search.SearchResultRanker
import com.naviveylin.core.search.resultMarkingOf
import com.naviveylin.searchaddress.SearchHistoryEntry
import com.naviveylin.util.formatDistanceKm
import kotlin.math.roundToInt
import com.naviveylin.mapstate.MapCanvasViewModel
import com.naviveylin.mapstate.SearchMode
import com.naviveylin.mapstate.distanceMeters
import com.naviveylin.mapstate.onHistoryEntrySelected
import com.naviveylin.mapstate.onPoiCategorySelected
import com.naviveylin.mapstate.onPoiEntryClick
import com.naviveylin.mapstate.onPoiFilterChanged
import com.naviveylin.mapstate.onPoiRadiusChanged
import com.naviveylin.mapoverlay.CompassButton

/**
 * Unified Material 3 search dialog (spec: search-dialog). One full-screen
 * search surface with a mode switch (Places / POIs / Contacts), suggestion
 * sources in Places mode, and per-mode content. The search field is shared:
 * it drives the location query in Places mode, filters the category chips in
 * POIs mode, and filters contacts in Contacts mode.
 *
 * Its embedded mini map takes the app's resolved dark presentation
 * ([isDarkPresentation]) — the dialog must not read `isSystemInDarkTheme()`
 * (see [CompassButton]).
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SearchDialog(
    searchMode: SearchMode,
    onModeSelected: (SearchMode) -> Unit,
    onDismiss: () -> Unit,
    // Places mode
    query: String,
    results: List<MergedSearchResult>,
    isSearching: Boolean,
    gpsAvailable: Boolean,
    adminRegionName: String?,
    /**
     * Point the row distances are measured from — the same value the result
     * list was ranked against, published by the search that produced it (spec:
     * search-result-ranking — "Distance reference for ordering and display");
     * null when neither a GPS fix nor a map center was available, in which case
     * no distance is shown.
     */
    distanceReference: SearchReference?,
    historyEntries: List<SearchHistoryEntry>,
    favoriteGroups: Map<String, List<FavoriteLocation>>,
    onQueryChanged: (String) -> Unit,
    onResultSelected: (LocationEntry) -> Unit,
    onSelectCurrentLocation: () -> Unit,
    onSelectFavorite: (FavoriteLocation) -> Unit,
    onHistoryEntrySelected: (String) -> Unit,
    // POIs mode
    poiCategory: String?,
    poiRadiusMeters: Double,
    poiResults: List<PoiEntry>,
    isPoiSearching: Boolean,
    poiError: String?,
    client: OSMScoutClient?,
    poiCenterLat: Double,
    poiCenterLon: Double,
    currentPosition: Pair<Double, Double>?,
    selectedPoi: Pair<Double, Double>?,
    onPoiCategorySelected: (String?) -> Unit,
    onPoiRadiusChanged: (Double) -> Unit,
    onPoiSearch: () -> Unit,
    isDarkPresentation: Boolean,
    onPoiEntryClick: (PoiEntry) -> Unit,
    /** Message sink for a rejected stylesheet-variant reload of the POI mini map (spec: map-styles). */
    onStyleLoadFailure: ((String) -> Unit)? = null,
    // Contacts mode
    addressBookAvailable: Boolean,
    contactsQuery: String,
    onContactsQueryChanged: (String) -> Unit,
    contactsContent: @Composable () -> Unit,
    /**
     * The POI name filter's term and its sink (spec: `search-dialog` — POIs mode offers a name
     * filter beside category and radius; change `poi-name-filter`, design D7). Defaults keep the
     * other modes' call sites untouched.
     */
    poiFilter: String = "",
    onPoiFilterChanged: (String) -> Unit = {},
    /**
     * True when the current POI search returned no candidate at all — the two empty states are
     * different answers and the sheet must not word them alike (spec: `poi-search` — No POIs in
     * range reads differently from no match).
     */
    poiCandidatesEmpty: Boolean = true
) {
    // The category dropdown replaces the shared field in POIs mode, so the
    // shared-field value/placeholder only apply to Places and Contacts.
    val isPlaces = searchMode == SearchMode.PLACES
    val fieldValue = if (isPlaces) query else contactsQuery
    val onFieldValueChange: (String) -> Unit =
        if (isPlaces) onQueryChanged else onContactsQueryChanged
    val placeholderRes =
        if (isPlaces) R.string.search_location_placeholder else R.string.address_book_search_hint

    SearchBar(
        inputField = {
            if (searchMode == SearchMode.POIS) {
                // The category dropdown replaces the shared field in POIs mode:
                // one editable field that filters the category list and shows
                // the selected category (spec: poi-search — category and
                // radius selection).
                PoiCategoryDropdown(
                    category = poiCategory,
                    onCategorySelected = onPoiCategorySelected
                )
            } else {
                SearchBarDefaults.InputField(
                    query = fieldValue,
                    onQueryChange = onFieldValueChange,
                    onSearch = {
                        // IME search action: Places searches as you type,
                        // Contacts filters as you type.
                    },
                    expanded = true,
                    onExpandedChange = { if (!it) onDismiss() },
                    placeholder = { Text(stringResource(placeholderRes)) },
                    leadingIcon = {
                        Icon(imageVector = Icons.Default.Search, contentDescription = null)
                    },
                    trailingIcon = {
                        if (fieldValue.isNotEmpty()) {
                            IconButton(onClick = { onFieldValueChange("") }) {
                                Icon(
                                    imageVector = Icons.Default.Close,
                                    contentDescription = stringResource(R.string.clear_search)
                                )
                            }
                        }
                    }
                )
            }
        },
        expanded = true,
        onExpandedChange = { if (!it) onDismiss() },
        // fillMaxWidth (not fillMaxSize): a tight min-height constraint makes
        // the SearchBar measure its input field at the full screen height.
        modifier = Modifier.fillMaxWidth()
    ) {
        SearchModeSwitcher(
            searchMode = searchMode,
            addressBookAvailable = addressBookAvailable,
            onModeSelected = onModeSelected
        )

        when (searchMode) {
            SearchMode.PLACES -> PlacesContent(
                query = query,
                results = results,
                client = client,
                isSearching = isSearching,
                gpsAvailable = gpsAvailable,
                adminRegionName = adminRegionName,
                distanceReference = distanceReference,
                historyEntries = historyEntries,
                favoriteGroups = favoriteGroups,
                onResultSelected = onResultSelected,
                onSelectCurrentLocation = onSelectCurrentLocation,
                onSelectFavorite = onSelectFavorite,
                onHistoryEntrySelected = onHistoryEntrySelected
            )

            SearchMode.POIS -> PoiContent(
                poiCategory = poiCategory,
                poiRadiusMeters = poiRadiusMeters,
                poiResults = poiResults,
                poiFilter = poiFilter,
                poiCandidatesEmpty = poiCandidatesEmpty,
                onPoiFilterChanged = onPoiFilterChanged,
                isPoiSearching = isPoiSearching,
                poiError = poiError,
                client = client,
                poiCenterLat = poiCenterLat,
                poiCenterLon = poiCenterLon,
                currentPosition = currentPosition,
                selectedPoi = selectedPoi,
                isDarkPresentation = isDarkPresentation,
                onStyleLoadFailure = onStyleLoadFailure,
                onPoiCategorySelected = onPoiCategorySelected,
                onPoiRadiusChanged = onPoiRadiusChanged,
                onPoiSearch = onPoiSearch,
                onPoiEntryClick = onPoiEntryClick
            )

            SearchMode.CONTACTS -> contactsContent()
        }
    }
}

/** Mode switch: Places / POIs / Contacts (Contacts hidden without READ_CONTACTS). */
@Composable
private fun SearchModeSwitcher(
    searchMode: SearchMode,
    addressBookAvailable: Boolean,
    onModeSelected: (SearchMode) -> Unit
) {
    val segmentCount = if (addressBookAvailable) 3 else 2
    SingleChoiceSegmentedButtonRow(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp, vertical = 4.dp)
    ) {
        SegmentedButton(
            selected = searchMode == SearchMode.PLACES,
            onClick = { onModeSelected(SearchMode.PLACES) },
            shape = SegmentedButtonDefaults.itemShape(index = 0, count = segmentCount)
        ) {
            Text(stringResource(R.string.search_mode_places))
        }
        SegmentedButton(
            selected = searchMode == SearchMode.POIS,
            onClick = { onModeSelected(SearchMode.POIS) },
            shape = SegmentedButtonDefaults.itemShape(index = 1, count = segmentCount)
        ) {
            Text(stringResource(R.string.search_mode_pois))
        }
        if (addressBookAvailable) {
            SegmentedButton(
                selected = searchMode == SearchMode.CONTACTS,
                onClick = { onModeSelected(SearchMode.CONTACTS) },
                shape = SegmentedButtonDefaults.itemShape(index = 2, count = segmentCount)
            ) {
                Text(stringResource(R.string.search_mode_contacts))
            }
        }
    }
}

/** Places mode: region scope line, suggestions on empty query, results. */
@Composable
private fun PlacesContent(
    query: String,
    results: List<MergedSearchResult>,
    client: OSMScoutClient?,
    isSearching: Boolean,
    gpsAvailable: Boolean,
    adminRegionName: String?,
    distanceReference: SearchReference?,
    historyEntries: List<SearchHistoryEntry>,
    favoriteGroups: Map<String, List<FavoriteLocation>>,
    onResultSelected: (LocationEntry) -> Unit,
    onSelectCurrentLocation: () -> Unit,
    onSelectFavorite: (FavoriteLocation) -> Unit,
    onHistoryEntrySelected: (String) -> Unit
) {
    val duplicateLabels = remember(results) {
        results.groupBy { it.entry.label }
            .filter { it.value.size > 1 }
            .keys
    }

    // The addresses of the rows of this result list, so a row that scrolls out and back does
    // not look the same position up twice, and a position without an address is not asked
    // for again (design D8). A new query publishes new results, which drops the whole cache.
    val addresses = remember(results) { RowAddressCache() }

    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .navigationBarsPadding()
            .padding(horizontal = 16.dp),
        contentPadding = PaddingValues(bottom = 24.dp)
    ) {
        if (adminRegionName != null) {
            item {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(bottom = 4.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Icon(
                        imageVector = Icons.Default.Place,
                        contentDescription = null,
                        modifier = Modifier.size(14.dp),
                        tint = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Spacer(modifier = Modifier.width(4.dp))
                    Text(
                        text = stringResource(R.string.searching_in_region, adminRegionName),
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
        }

        if (query.isEmpty()) {
            item {
                SuggestionsSection(
                    gpsAvailable = gpsAvailable,
                    historyEntries = historyEntries,
                    favoriteGroups = favoriteGroups,
                    onSelectCurrentLocation = onSelectCurrentLocation,
                    onSelectFavorite = onSelectFavorite,
                    onHistoryEntrySelected = onHistoryEntrySelected
                )
            }
        }

        when {
            isSearching -> item {
                Box(
                    modifier = Modifier.fillMaxWidth(),
                    contentAlignment = Alignment.Center
                ) {
                    CircularProgressIndicator(modifier = Modifier.padding(16.dp))
                }
            }

            results.isEmpty() && query.length >= 2 -> item {
                Text(
                    text = stringResource(R.string.no_results_found),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(16.dp)
                )
            }

            results.isNotEmpty() -> {
                items(results) { result ->
                    val entry = result.entry
                    val isDuplicate = entry.label in duplicateLabels
                    if (needsResolvedAddress(entry) && !addresses.contains(entry.lat, entry.lon)) {
                        LaunchedEffect(entry.lat, entry.lon) {
                            addresses.put(entry.lat, entry.lon, resolveRowAddress(client, entry))
                        }
                    }
                    SearchResultItem(
                        entry = entry,
                        isFavorite = result.isFavorite,
                        isPerfect = result.isPerfectMatch,
                        detailText = rowDetail(
                            entry = entry,
                            isDuplicate = isDuplicate,
                            resolvedAddress = addresses.get(entry.lat, entry.lon)
                        ),
                        distanceText = distanceFromReference(entry, distanceReference),
                        typeIcon = rememberRowTypeIcon(client, entry.objectTypeName),
                        onClick = { onResultSelected(entry) }
                    )
                    HorizontalDivider()
                }
            }
        }
    }
}

/**
 * Suggestions shown on an empty Places query: recent searches as chips
 * (youngest first), favorite locations as rows, and the current location.
 */
@Composable
private fun SuggestionsSection(
    gpsAvailable: Boolean,
    historyEntries: List<SearchHistoryEntry>,
    favoriteGroups: Map<String, List<FavoriteLocation>>,
    onSelectCurrentLocation: () -> Unit,
    onSelectFavorite: (FavoriteLocation) -> Unit,
    onHistoryEntrySelected: (String) -> Unit
) {
    Column {
        if (historyEntries.isNotEmpty()) {
            Text(
                text = stringResource(R.string.search_recent),
                style = MaterialTheme.typography.labelMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.padding(top = 8.dp, bottom = 4.dp)
            )
            LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                items(historyEntries) { entry ->
                    SuggestionChip(
                        onClick = { onHistoryEntrySelected(entry.text) },
                        label = { Text(entry.text) }
                    )
                }
            }
        }

        val allFavorites = favoriteGroups.values.flatten()
        if (allFavorites.isNotEmpty()) {
            Text(
                text = stringResource(R.string.search_favorites_section),
                style = MaterialTheme.typography.labelMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.padding(top = 12.dp, bottom = 4.dp)
            )
            allFavorites.forEach { fav ->
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clickable(onClick = { onSelectFavorite(fav) })
                        .padding(vertical = 10.dp, horizontal = 4.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Icon(
                        imageVector = Icons.Default.Favorite,
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.primary,
                        modifier = Modifier.padding(end = 12.dp)
                    )
                    Text(
                        text = fav.name,
                        style = MaterialTheme.typography.bodyLarge
                    )
                }
                HorizontalDivider()
            }
        }

        if (gpsAvailable) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clickable(onClick = onSelectCurrentLocation)
                    .padding(vertical = 10.dp, horizontal = 4.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Icon(
                    imageVector = Icons.Default.MyLocation,
                    contentDescription = null,
                    tint = MaterialTheme.colorScheme.primary,
                    modifier = Modifier.padding(end = 12.dp)
                )
                Text(
                    text = stringResource(R.string.current_location),
                    style = MaterialTheme.typography.bodyLarge
                )
            }
            HorizontalDivider()
        }
    }
}

/**
 * Searchable category dropdown rendered in the SearchBar field slot while in
 * POIs mode (spec: poi-search — category and radius selection). The editable
 * field filters the category list by typing; selecting a category shows its
 * label in the field; editing or the clear button deselects.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun PoiCategoryDropdown(
    category: String?,
    onCategorySelected: (String?) -> Unit
) {
    val categories = remember { PoiCategories.getCategoryTypes().keys.toList() }
    val categoryLabels = categories.associateWith { id ->
        stringResource(categoryLabelRes(id))
    }
    var query by remember { mutableStateOf("") }
    var expanded by remember { mutableStateOf(false) }
    // Keep the field in sync when the selection changes externally (e.g.
    // state restore); typing below clears the selection, so this only fires
    // on pick/restore.
    LaunchedEffect(category) {
        if (category != null) query = categoryLabels[category]!!
    }
    val filteredCategories = if (query.isBlank()) {
        categories
    } else {
        categories.filter { categoryLabels[it]!!.contains(query, ignoreCase = true) }
    }

    ExposedDropdownMenuBox(
        expanded = expanded,
        onExpandedChange = { expanded = it },
        modifier = Modifier.fillMaxWidth()
    ) {
        OutlinedTextField(
            value = query,
            onValueChange = { text ->
                query = text
                // The field text is the source of truth: editing it
                // invalidates any previously selected category.
                if (category != null && text != categoryLabels[category]) {
                    onCategorySelected(null)
                }
                expanded = true
            },
            label = { Text(stringResource(R.string.poi_search_category)) },
            placeholder = { Text(stringResource(R.string.poi_search_category_placeholder)) },
            trailingIcon = {
                if (category != null || query.isNotEmpty()) {
                    IconButton(onClick = {
                        onCategorySelected(null)
                        query = ""
                    }) {
                        Icon(
                            imageVector = Icons.Default.Close,
                            contentDescription = stringResource(R.string.poi_search_clear_category)
                        )
                    }
                } else {
                    ExposedDropdownMenuDefaults.TrailingIcon(expanded = expanded)
                }
            },
            singleLine = true,
            modifier = Modifier
                .fillMaxWidth()
                .testTag("poi_category_field")
                .menuAnchor(MenuAnchorType.PrimaryEditable)
        )
        ExposedDropdownMenu(
            expanded = expanded,
            onDismissRequest = { expanded = false },
            modifier = Modifier.testTag("poi_category_menu")
        ) {
            filteredCategories.forEach { id ->
                DropdownMenuItem(
                    text = { Text(categoryLabels[id]!!) },
                    onClick = {
                        onCategorySelected(if (category == id) null else id)
                        query = if (category == id) "" else categoryLabels[id]!!
                        expanded = false
                    }
                )
            }
            if (filteredCategories.isEmpty()) {
                Text(
                    text = stringResource(R.string.poi_search_no_category_match),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(16.dp)
                )
            }
        }
    }
}

/**
 * POIs mode: radius slider, explicit search button, and results with embedded
 * map. The category dropdown lives in the SearchBar field slot (see
 * [PoiCategoryDropdown]).
 */
@Composable
private fun PoiContent(
    poiCategory: String?,
    poiRadiusMeters: Double,
    poiResults: List<PoiEntry>,
    poiFilter: String,
    poiCandidatesEmpty: Boolean,
    isPoiSearching: Boolean,
    poiError: String?,
    client: OSMScoutClient?,
    poiCenterLat: Double,
    poiCenterLon: Double,
    currentPosition: Pair<Double, Double>?,
    selectedPoi: Pair<Double, Double>?,
    onPoiCategorySelected: (String?) -> Unit,
    onPoiRadiusChanged: (Double) -> Unit,
    onPoiSearch: () -> Unit,
    onPoiFilterChanged: (String) -> Unit,
    isDarkPresentation: Boolean,
    onPoiEntryClick: (PoiEntry) -> Unit,
    /** Message sink for a rejected stylesheet-variant reload of the POI mini map (spec: map-styles). */
    onStyleLoadFailure: ((String) -> Unit)? = null
) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .navigationBarsPadding()
            .padding(horizontal = 16.dp)
    ) {
        // Radius slider over the shared radius steps
        Text(
            text = stringResource(R.string.poi_search_radius, formatDistanceKm(poiRadiusMeters)),
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant
        )
        val steps = MapCanvasViewModel.POI_RADIUS_STEPS_M
        var sliderIndex by remember(poiRadiusMeters) {
            mutableFloatStateOf(radiusToIndex(poiRadiusMeters, steps).toFloat())
        }
        Slider(
            value = sliderIndex,
            onValueChange = { idx ->
                sliderIndex = idx
                val step = idx.roundToInt().coerceIn(0, steps.size - 1)
                onPoiRadiusChanged(steps[step])
            },
            valueRange = 0f..(steps.size - 1).toFloat(),
            steps = (steps.size - 2).coerceAtLeast(0)
        )

        Spacer(modifier = Modifier.height(4.dp))

        // The name filter: a field beside the category dropdown and the radius slider. Typing it
        // runs no search and enables nothing (spec: `search-dialog` — POIs mode offers a name
        // filter beside category and radius), so it sits above the explicit trigger.
        OutlinedTextField(
            value = poiFilter,
            onValueChange = onPoiFilterChanged,
            label = { Text(stringResource(com.naviveylin.core.R.string.poi_filter_label)) },
            singleLine = true,
            modifier = Modifier
                .fillMaxWidth()
                .testTag("poi_filter_field")
        )

        Spacer(modifier = Modifier.height(4.dp))

        // Explicit search trigger — disabled until a category is selected
        Button(
            onClick = onPoiSearch,
            enabled = poiCategory != null,
            modifier = Modifier.fillMaxWidth()
        ) {
            Text(stringResource(R.string.poi_search_button))
        }

        Spacer(modifier = Modifier.height(8.dp))

        when {
            isPoiSearching -> {
                CircularProgressIndicator(
                    modifier = Modifier
                        .align(Alignment.CenterHorizontally)
                        .padding(16.dp)
                )
            }

            poiError != null -> {
                Text(
                    text = poiError,
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.error,
                    modifier = Modifier.padding(16.dp)
                )
            }

            // Two empty answers read differently: a term that matches none of the candidates is not
            // the same as a radius that holds no POI of the category (spec: `poi-search` — A filter
            // that matches nothing says so; No POIs in range reads differently from no match).
            poiResults.isEmpty() && poiCategory != null && poiFilter.isNotBlank() && !poiCandidatesEmpty -> {
                Text(
                    text = stringResource(
                        com.naviveylin.core.R.string.poi_filter_no_match, poiFilter
                    ),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(16.dp)
                )
            }

            poiResults.isEmpty() && poiCategory != null -> {
                Text(
                    text = stringResource(R.string.poi_search_empty),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(16.dp)
                )
            }

            poiResults.isNotEmpty() && client != null -> {
                PoiResultsWithMap(
                    client = client,
                    results = poiResults,
                    centerLat = poiCenterLat,
                    centerLon = poiCenterLon,
                    radiusMeters = poiRadiusMeters,
                    currentPosition = currentPosition,
                    selectedPoi = selectedPoi,
                    isDarkPresentation = isDarkPresentation,
                    onStyleLoadFailure = onStyleLoadFailure,
                    onEntryClick = onPoiEntryClick,
                    modifier = Modifier
                        .fillMaxWidth()
                        .weight(1f)
                )
            }

            poiResults.isNotEmpty() -> {
                LazyColumn(
                    modifier = Modifier
                        .fillMaxWidth()
                        .heightIn(max = 320.dp)
                ) {
                    items(poiResults) { entry ->
                        PoiResultItem(
                            entry = entry,
                            onClick = { onPoiEntryClick(entry) }
                        )
                        HorizontalDivider()
                    }
                }
            }
        }
    }
}

/**
 * Test tag of a result row's leading artwork, so a UI test can assert that a row carries an
 * icon, a marking, both or neither (change `search-result-row-content`, task 4.4).
 */
internal const val SearchRowIconTag = "search_row_icon"

/**
 * One result row: the leading artwork, the identifying first line and the detail line.
 *
 * `internal` rather than file-private so the row's rendering is testable against the shared
 * composers and the fake client, the same reason `buildDisambiguationDetail` was internal
 * before it moved to `:core` (change `search-result-row-content`, task 4.4).
 *
 * @param detailText the row's detail line, already composed (spec: `location-search` —
 *   Result item display); null hides it
 * @param typeIcon the entry's type artwork, already resolved; null shows the marking alone
 */
@Composable
internal fun SearchResultItem(
    entry: LocationEntry,
    isFavorite: Boolean = false,
    isPerfect: Boolean = false,
    detailText: String? = null,
    distanceText: String? = null,
    typeIcon: Bitmap? = null,
    onClick: () -> Unit
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(onClick = onClick)
            .padding(vertical = 12.dp, horizontal = 4.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        val marking = resultMarkingOf(isFavorite = isFavorite, isPerfect = isPerfect)
        if (marking != ResultMarking.NONE || typeIcon != null) {
            // One leading slot holds both facts (spec: search-result-row-icon — "One leading
            // slot carries icon and marking together"); the composite keeps the marking at the
            // offset it has on a row without an icon. Only the marking is drawn in the primary
            // colour: the type artwork keeps the stylesheet's own colours.
            Image(
                bitmap = ResultMarkings.bitmapFor(
                    marking = marking,
                    typeIcon = typeIcon,
                    markingColor = MaterialTheme.colorScheme.primary.toArgb()
                ).asImageBitmap(),
                contentDescription = markingContentDescription(marking),
                modifier = Modifier
                    .padding(end = 12.dp)
                    .testTag(SearchRowIconTag)
            )
        }
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = rowTitle(entry),
                style = MaterialTheme.typography.bodyLarge
            )
            if (detailText != null) {
                Text(
                    text = detailText,
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        }
        if (distanceText != null) {
            Text(
                text = distanceText,
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.padding(start = 8.dp)
            )
        }
    }
}

/** Accessibility label for a row's marking; states both facts when both apply. */
@Composable
private fun markingContentDescription(marking: ResultMarking): String? = when (marking) {
    ResultMarking.NONE -> null
    ResultMarking.FAVORITE -> stringResource(R.string.favorite_marker)
    ResultMarking.PERFECT -> stringResource(R.string.search_result_exact_match)
    ResultMarking.FAVORITE_AND_PERFECT -> stringResource(R.string.search_result_exact_match_and_favorite)
}

/** Distance from the ranking reference to a result as a km string, or null when not computable. */
@Composable
private fun distanceFromReference(entry: LocationEntry, reference: SearchReference?): String? {
    val meters = SearchResultRanker.distanceMeters(entry, reference) ?: return null
    return stringResource(R.string.distance_unit_km, formatDistanceKm(meters))
}

