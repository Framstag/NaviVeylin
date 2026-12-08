package com.naviveylin.ui.route

import androidx.compose.foundation.Image
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material.icons.filled.MyLocation
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import com.framstag.libosmscout.client.LocationEntry
import com.framstag.libosmscout.client.OSMScoutClient
import com.framstag.libosmscout.client.Vehicle
import com.naviveylin.R
import com.naviveylin.core.platform.ResultMarkings
import com.naviveylin.core.search.needsResolvedAddress
import com.naviveylin.core.search.rowDetail
import com.naviveylin.core.search.rowTitle
import com.naviveylin.platform.map.RowAddressCache
import com.naviveylin.platform.map.rememberRowTypeIcon
import com.naviveylin.platform.map.resolveRowAddress
import com.naviveylin.core.search.ResultMarking
import com.naviveylin.core.search.SearchQueryParser
import com.naviveylin.core.search.SearchReference
import com.naviveylin.core.search.SearchResultRanker
import com.naviveylin.util.formatDistanceKm

@Composable
internal fun RouteSearchField(
    value: String,
    placeholder: String,
    isActive: Boolean,
    onFocus: () -> Unit,
    onBlur: () -> Unit = {},
    onQueryChanged: (String) -> Unit,
    onClear: () -> Unit,
    enabled: Boolean = true,
    requestFocus: Boolean = false
) {
    val isReadOnly = value.isNotEmpty() && !isActive
    // A field that is opened programmatically (tapping the read-only route line, which is how
    // the edit path is reached while a route is on screen) must take focus itself: an
    // unfocused field reports a focus loss straight away and closes the edit state again.
    val focusRequester = remember { FocusRequester() }
    LaunchedEffect(requestFocus) {
        if (requestFocus) {
            runCatching { focusRequester.requestFocus() }
        }
    }

    OutlinedTextField(
        value = value,
        onValueChange = { newValue ->
            if (isActive) {
                onQueryChanged(newValue)
            } else if (!isReadOnly) {
                onFocus()
            }
        },
        modifier = Modifier
            .fillMaxWidth()
            .focusRequester(focusRequester)
            .onFocusChanged { focusState ->
                // Tap on an empty field must open the results popup (with the
                // convenience entries) immediately — not only after the first
                // keystroke. Losing focus closes the popup again.
                if (focusState.isFocused) {
                    onFocus()
                } else {
                    onBlur()
                }
            },
        placeholder = { Text(placeholder) },
        readOnly = isReadOnly,
        leadingIcon = {
            Icon(
                imageVector = Icons.Default.Search,
                contentDescription = null
            )
        },
        trailingIcon = {
            if (value.isNotEmpty()) {
                IconButton(onClick = onClear) {
                    Icon(
                        imageVector = Icons.Default.Close,
                        contentDescription = stringResource(R.string.clear)
                    )
                }
            }
        },
        singleLine = true,
        enabled = enabled
    )
}

@Composable
internal fun RouteSearchResults(
    query: String,
    results: List<LocationEntry>,
    client: OSMScoutClient?,
    isSearching: Boolean,
    gpsAvailable: Boolean,
    reference: SearchReference?,
    onSelectCurrentLocation: () -> Unit,
    onSelectFavorite: () -> Unit,
    onSelectResult: (LocationEntry) -> Unit
) {
    // The perfect-match fact is derived from the same query the ranking used, so
    // the marking and the order agree (spec: search-result-ranking).
    val criteria = remember(query) { SearchQueryParser.criteriaOf(query) }
    // The same row composition as the search dialog: a shared label shows what tells the
    // entries apart, and a name hit gets the address resolved at its position
    // (spec: location-search — Result item display).
    val duplicateLabels = remember(results) {
        results.groupBy { it.label }
            .filter { it.value.size > 1 }
            .keys
    }
    val addresses = remember(results) { RowAddressCache() }
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .heightIn(max = 200.dp)
    ) {
        // Convenience entries (Current Location, Select Favorite) are shown
        // only while the query is empty. Typing a query lists search results
        // only; clearing the field restores both entries immediately.
        if (query.isEmpty()) {
            // First entry: Current Location (if GPS available)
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

            // Second entry: Select Favorite
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clickable(onClick = onSelectFavorite)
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
                    text = stringResource(R.string.select_favorite),
                    style = MaterialTheme.typography.bodyLarge
                )
            }
            HorizontalDivider()
        }

        // Search results
        when {
            isSearching -> {
                CircularProgressIndicator(
                    modifier = Modifier
                        .align(Alignment.CenterHorizontally)
                        .padding(16.dp)
                        .size(24.dp)
                )
            }

            query.length >= 2 && results.isEmpty() -> {
                Text(
                    text = stringResource(R.string.no_results_found),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(16.dp)
                )
            }

            results.isNotEmpty() -> {
                LazyColumn(
                    modifier = Modifier.heightIn(max = 160.dp)
                ) {
                    items(results) { entry ->
                        // Distance from the ranking reference, right-aligned in a
                        // smaller font (spec: location-search — Result distance
                        // display); the same point the order was computed from.
                        val meters = SearchResultRanker.distanceMeters(entry, reference)
                        val distanceText = if (meters != null) {
                            stringResource(R.string.distance_unit_km, formatDistanceKm(meters))
                        } else {
                            null
                        }
                        val isPerfect = SearchResultRanker.isPerfectMatch(entry, criteria)
                        if (needsResolvedAddress(entry) && !addresses.contains(entry.lat, entry.lon)) {
                            LaunchedEffect(entry.lat, entry.lon) {
                                addresses.put(entry.lat, entry.lon, resolveRowAddress(client, entry))
                            }
                        }
                        val marking = if (isPerfect) ResultMarking.PERFECT else ResultMarking.NONE
                        val typeIcon = rememberRowTypeIcon(client, entry.objectTypeName)
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clickable(onClick = { onSelectResult(entry) })
                                .padding(vertical = 10.dp, horizontal = 4.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            if (marking != ResultMarking.NONE || typeIcon != null) {
                                Image(
                                    bitmap = ResultMarkings.bitmapFor(marking, typeIcon).asImageBitmap(),
                                    contentDescription = if (isPerfect) {
                                        stringResource(R.string.search_result_exact_match)
                                    } else {
                                        null
                                    },
                                    colorFilter = ColorFilter.tint(MaterialTheme.colorScheme.primary),
                                    modifier = Modifier.padding(end = 12.dp)
                                )
                            }
                            Column(modifier = Modifier.weight(1f)) {
                                Text(
                                    text = rowTitle(entry),
                                    style = MaterialTheme.typography.bodyMedium
                                )
                                val detailText = rowDetail(
                                    entry = entry,
                                    isDuplicate = entry.label in duplicateLabels,
                                    resolvedAddress = addresses.get(entry.lat, entry.lon)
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
                        HorizontalDivider()
                    }
                }
            }
        }
    }
}

@Composable
internal fun VehicleButton(
    label: String,
    selected: Boolean,
    onClick: () -> Unit
) {
    val color = if (selected) {
        MaterialTheme.colorScheme.primary
    } else {
        MaterialTheme.colorScheme.surfaceVariant
    }
    val textColor = if (selected) {
        MaterialTheme.colorScheme.onPrimary
    } else {
        MaterialTheme.colorScheme.onSurface
    }

    FilledTonalButton(
        onClick = onClick,
        colors = ButtonDefaults.filledTonalButtonColors(
            containerColor = color
        ),
        modifier = Modifier.height(40.dp)
    ) {
        Text(
            text = label,
            color = textColor,
            style = MaterialTheme.typography.bodyMedium
        )
    }
}
