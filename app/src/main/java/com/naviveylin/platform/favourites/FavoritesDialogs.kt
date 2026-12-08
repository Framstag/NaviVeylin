package com.naviveylin.platform.favourites

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material.icons.filled.Star
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.RadioButton
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.framstag.libosmscout.client.FavoriteLocation
import com.naviveylin.R
import com.naviveylin.core.guidance.formatCoordinate
import com.naviveylin.core.guidance.parseLatitude
import com.naviveylin.core.guidance.parseLongitude
import com.naviveylin.feature.favourites.StarredOrder
import sh.calvin.reorderable.ReorderableItem
import sh.calvin.reorderable.rememberReorderableLazyListState

@Composable
internal fun MoveFavoriteToGroupDialog(
    favoriteName: String,
    candidateGroups: List<String>,
    onConfirm: (targetGroup: String) -> Unit,
    onDismiss: () -> Unit
) {
    // Sentinel for the "create a new group" choice: it is not a group name, and
    // group names are unique, so it cannot collide with one.
    val newGroupChoice = "\u0000new-group"

    var selected by remember { mutableStateOf(candidateGroups.firstOrNull() ?: newGroupChoice) }
    var newGroupName by remember { mutableStateOf("") }

    val target = if (selected == newGroupChoice) newGroupName.trim() else selected

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(stringResource(R.string.move_favorite_to_group_title, favoriteName)) },
        text = {
            Column(
                modifier = Modifier
                    .heightIn(max = 280.dp)
                    .verticalScroll(rememberScrollState())
            ) {
                candidateGroups.forEach { groupName ->
                    MoveTargetRow(
                        label = groupName,
                        selected = selected == groupName,
                        onSelect = { selected = groupName }
                    )
                }
                MoveTargetRow(
                    label = stringResource(R.string.new_group_title),
                    selected = selected == newGroupChoice,
                    onSelect = { selected = newGroupChoice }
                )
                if (selected == newGroupChoice) {
                    OutlinedTextField(
                        value = newGroupName,
                        onValueChange = { newGroupName = it },
                        label = { Text(stringResource(R.string.new_group_name)) },
                        singleLine = true,
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(top = 8.dp)
                    )
                }
            }
        },
        confirmButton = {
            TextButton(
                onClick = { onConfirm(target) },
                enabled = target.isNotEmpty()
            ) {
                Text(stringResource(R.string.ok))
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text(stringResource(R.string.cancel))
            }
        }
    )
}

/** One selectable destination row of [MoveFavoriteToGroupDialog]. */
@Composable
private fun MoveTargetRow(
    label: String,
    selected: Boolean,
    onSelect: () -> Unit
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(onClick = onSelect)
            .padding(vertical = 4.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        RadioButton(selected = selected, onClick = onSelect)
        Text(
            text = label,
            style = MaterialTheme.typography.bodyLarge,
            modifier = Modifier.padding(start = 8.dp)
        )
    }
}

@Composable
internal fun TextFieldDialog(
    title: String,
    label: String,
    initialValue: String = "",
    onConfirm: (String) -> Unit,
    onDismiss: () -> Unit
) {
    var text by remember { mutableStateOf(initialValue) }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(title) },
        text = {
            OutlinedTextField(
                value = text,
                onValueChange = { text = it },
                label = { Text(label) },
                singleLine = true,
                modifier = Modifier.fillMaxWidth()
            )
        },
        confirmButton = {
            TextButton(
                onClick = { onConfirm(text) },
                enabled = text.isNotEmpty()
            ) {
                Text(stringResource(R.string.ok))
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text(stringResource(R.string.cancel))
            }
        }
    )
}

/**
 * The starred chip bar (spec `fav-starred-chip-bar` — one flat sequence in the
 * stored starred order, tap to route; spec `starred-ordering` — the order itself).
 *
 * The sequence is the stored starred order, which spans all groups, so the bar has no
 * group blocks and a chip's group is its secondary line. The drag keeps a working copy
 * of the order and commits only the position the chip was released at — the same shape
 * as [GroupDetailList] and [GroupGrid] — so a sheet dismissed mid-drag writes nothing
 * and a drag that ends where it started writes nothing.
 */
@Composable
internal fun StarredChipBar(
    starredFavorites: List<Pair<String, FavoriteLocation>>,
    onChipClick: (groupName: String, fav: FavoriteLocation) -> Unit,
    onReorder: (groupName: String, favName: String, newIndex: Int) -> Unit
) {
    val listState = rememberLazyListState()

    // Working copy owned by this composable: the drag reorders this list, the store is
    // only told about the position the chip ends up in (same shape as the group detail
    // list and the group grid).
    var workingOrder by remember { mutableStateOf(starredFavorites) }

    // A drag end records the intended position here. The effect below commits it while
    // the sheet is still composed, so a sheet dismissed mid-drag (back gesture) cancels
    // the commit instead of writing a half-dragged order.
    var pendingReorder by remember { mutableStateOf<Triple<String, String, Int>?>(null) }

    // A long press is the drag gesture, so the tap the chip's own click detector still
    // delivers when the chip is released where it was picked up must not route. The
    // flag is set only for a release that committed nothing (a drag that moved has no
    // lingering tap) and is cleared by the next press, so it can never swallow a
    // genuine tap of a later gesture.
    var suppressNextTap by remember { mutableStateOf(false) }

    val reorderableState = rememberReorderableLazyListState(listState) { from, to ->
        // The bar has no leading item, so a lazy-row index is a starred-order index.
        workingOrder = StarredOrder.move(workingOrder, fromIndex = from.index, toIndex = to.index)
    }

    // Re-sync from the stored order whenever nothing is being dragged.
    LaunchedEffect(starredFavorites, reorderableState.isAnyItemDragging) {
        if (!reorderableState.isAnyItemDragging) {
            workingOrder = starredFavorites
        }
    }

    LaunchedEffect(pendingReorder) {
        pendingReorder?.let { (groupName, favName, newIndex) ->
            pendingReorder = null
            onReorder(groupName, favName, newIndex)
        }
    }

    LazyRow(
        state = listState,
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 12.dp, vertical = 4.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        items(workingOrder, key = { StarredOrder.keyOf(it) }) { entry ->
            val groupName = entry.first
            val fav = entry.second
            ReorderableItem(state = reorderableState, key = StarredOrder.keyOf(entry)) { isDragging ->
                FilterChip(
                    selected = false,
                    onClick = {
                        if (suppressNextTap) {
                            suppressNextTap = false
                        } else {
                            onChipClick(groupName, fav)
                        }
                    },
                    label = {
                        Column {
                            Text(
                                text = fav.name,
                                style = MaterialTheme.typography.labelLarge,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                            // The group stays visible: the bar is one sequence across
                            // groups, so the secondary line is what tells them apart.
                            Text(
                                text = groupName,
                                style = MaterialTheme.typography.labelSmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                        }
                    },
                    leadingIcon = {
                        Icon(
                            imageVector = Icons.Default.Star,
                            contentDescription = stringResource(R.string.reorder_starred),
                            modifier = Modifier.size(16.dp),
                            tint = if (isDragging) {
                                MaterialTheme.colorScheme.onSurfaceVariant
                            } else {
                                MaterialTheme.colorScheme.primary
                            }
                        )
                    },
                    // Only a long press lifts a chip, so a short tap keeps opening the
                    // route panel and a horizontal swipe keeps scrolling the bar.
                    modifier = Modifier.longPressDraggableHandle(
                        // The long press is the drag gesture; the chip's own click detector
                        // still delivers a tap on release, so it is suppressed for the
                        // gesture. A drag that commits a move clears the suppression again
                        // after the gesture's tap has been delivered (or never was), so it
                        // cannot swallow a later genuine tap.
                        onDragStarted = { suppressNextTap = true },
                        onDragStopped = {
                            // WYSIWYG: persist the position the chip ended up in, unless
                            // nothing changed.
                            StarredOrder.commitIndex(
                                working = workingOrder,
                                stored = starredFavorites,
                                groupName = groupName,
                                favName = fav.name
                            )?.let { newIndex ->
                                suppressNextTap = false
                                pendingReorder = Triple(groupName, fav.name, newIndex)
                            }
                        }
                    )
                )
            }
        }
    }
}

/** Predefined Material color palette for group color assignment. */
private val colorPalette = listOf(
    "#F44336", // Red
    "#E91E63", // Pink
    "#9C27B0", // Purple
    "#673AB7", // Deep Purple
    "#3F51B5", // Indigo
    "#2196F3", // Blue
    "#03A9F4", // Light Blue
    "#009688", // Teal
    "#4CAF50", // Green
    "#8BC34A", // Light Green
    "#FF9800", // Orange
    "#FF5722", // Deep Orange
    "#795548", // Brown
    "#607D8B", // Blue Grey
)

@Composable
internal fun ColorPickerDialog(
    currentColor: String?,
    onColorSelected: (String?) -> Unit,
    onDismiss: () -> Unit
) {
    var selectedColor by remember { mutableStateOf(currentColor) }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(stringResource(R.string.group_color)) },
        text = {
            Column {
                if (currentColor != null) {
                    TextButton(
                        onClick = {
                            onColorSelected(null)
                            onDismiss()
                        },
                        modifier = Modifier.padding(bottom = 8.dp)
                    ) {
                        Text(stringResource(R.string.remove_color))
                    }
                }
                LazyVerticalGrid(
                    columns = GridCells.Adaptive(minSize = 48.dp),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp),
                    modifier = Modifier.height(280.dp)
                ) {
                    items(colorPalette, key = { it }) { hex ->
                        val isSelected = hex == selectedColor
                        Box(
                            modifier = Modifier
                                .size(40.dp)
                                .clip(CircleShape)
                                .background(Color(android.graphics.Color.parseColor(hex)))
                                .then(
                                    if (isSelected) {
                                        Modifier.border(3.dp, MaterialTheme.colorScheme.onSurface, CircleShape)
                                    } else {
                                        Modifier
                                    }
                                )
                                .clickable { selectedColor = hex },
                            contentAlignment = Alignment.Center
                        ) {
                            if (isSelected) {
                                Icon(
                                    Icons.Default.Check,
                                    contentDescription = stringResource(R.string.selected),
                                    tint = Color.White,
                                    modifier = Modifier.size(20.dp)
                                )
                            }
                        }
                    }
                }
            }
        },
        confirmButton = {
            TextButton(
                onClick = {
                    onColorSelected(selectedColor)
                    onDismiss()
                },
                enabled = selectedColor != null
            ) {
                Text(stringResource(R.string.ok))
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text(stringResource(R.string.cancel))
            }
        }
    )
}

@Composable
internal fun AddFavoriteDialog(
    groupName: String,
    initialLat: Double = 0.0,
    initialLon: Double = 0.0,
    onConfirm: (name: String, lat: Double, lon: Double) -> Unit,
    onDismiss: () -> Unit
) {
    var name by remember { mutableStateOf("") }
    // Prefill from the field helper, so the text is parseable again by Save
    // (spec: fav-management-ui — Prefilled coordinates can be saved unchanged;
    // i18n-l10n — Coordinate string is locale-stable).
    var latText by remember {
        mutableStateOf(if (initialLat != 0.0) formatCoordinate(initialLat) else "")
    }
    var lonText by remember {
        mutableStateOf(if (initialLon != 0.0) formatCoordinate(initialLon) else "")
    }
    // Parse once: the button's enabled state and the confirm action must agree.
    val parsedLat = parseLatitude(latText)
    val parsedLon = parseLongitude(lonText)

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(stringResource(R.string.add_favorite_to_group, groupName)) },
        text = {
            Column {
                OutlinedTextField(
                    value = name,
                    onValueChange = { name = it },
                    label = { Text(stringResource(R.string.name)) },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth()
                )
                Spacer(modifier = Modifier.height(8.dp))
                OutlinedTextField(
                    value = latText,
                    onValueChange = { latText = it },
                    label = { Text(stringResource(R.string.latitude)) },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth()
                )
                Spacer(modifier = Modifier.height(8.dp))
                OutlinedTextField(
                    value = lonText,
                    onValueChange = { lonText = it },
                    label = { Text(stringResource(R.string.longitude)) },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth()
                )
            }
        },
        confirmButton = {
            TextButton(
                onClick = {
                    if (name.isNotEmpty() && parsedLat != null && parsedLon != null) {
                        onConfirm(name, parsedLat, parsedLon)
                    }
                },
                enabled = name.isNotEmpty() && parsedLat != null && parsedLon != null
            ) {
                Text(stringResource(R.string.save))
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text(stringResource(R.string.cancel))
            }
        }
    )
}
