package com.naviveylin.platform.favourites

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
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
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyGridState
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.grid.rememberLazyGridState
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Create
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.DragHandle
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material.icons.filled.MoreVert
import androidx.compose.material.icons.filled.MyLocation
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.filled.StarBorder
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.RadioButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.hilt.navigation.compose.hiltViewModel
import com.framstag.libosmscout.client.FavoriteLocation
import com.naviveylin.R
import com.naviveylin.core.guidance.formatCoordinate
import com.naviveylin.core.guidance.formatCoordinatePair
import com.naviveylin.core.guidance.parseLatitude
import com.naviveylin.core.guidance.parseLongitude
import com.naviveylin.core.runtime.orderedGroupNames
import com.naviveylin.feature.favourites.FavoriteOrder
import com.naviveylin.feature.favourites.GroupOrder
import com.naviveylin.feature.favourites.StarredOrder
import sh.calvin.reorderable.ReorderableItem
import sh.calvin.reorderable.rememberReorderableLazyGridState
import sh.calvin.reorderable.rememberReorderableLazyListState

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun FavoritesSheet(
    mapCenterLat: Double,
    mapCenterLon: Double,
    onDismiss: () -> Unit,
    onFavoriteClick: (FavoriteLocation) -> Unit = {},
    onChipRouteTo: (FavoriteLocation) -> Unit = {},
    viewModel: FavoritesViewModel = hiltViewModel()
) {
    val state by viewModel.uiState.collectAsState()
    val snackbarHostState = remember { SnackbarHostState() }

    // Reset to main screen every time the sheet opens
    LaunchedEffect(Unit) {
        viewModel.selectGroup(null)
    }

    // Show snackbar messages
    LaunchedEffect(state.snackbarMessage) {
        state.snackbarMessage?.let {
            snackbarHostState.showSnackbar(it)
            viewModel.clearSnackbar()
        }
    }

    // Dialog states
    var showAddGroupDialog by remember { mutableStateOf(false) }
    var showDeleteGroupDialog by remember { mutableStateOf<String?>(null) }
    var showRenameGroupDialog by remember { mutableStateOf<String?>(null) }
    var showAddFavDialog by remember { mutableStateOf<String?>(null) }
    var showDeleteFavDialog by remember { mutableStateOf<Pair<String, String>?>(null) }
    var showRenameFavDialog by remember { mutableStateOf<Pair<String, String>?>(null) }
    var showAddMapLocDialog by remember { mutableStateOf(false) }
    var showColorPickerGroup by remember { mutableStateOf<String?>(null) }
    // (source group, favorite name) of the favorite being moved to another group.
    var moveFavDialog by remember { mutableStateOf<Pair<String, String>?>(null) }
    var targetScrollFavName by remember { mutableStateOf<String?>(null) }
    val groupDetailListState = remember { androidx.compose.foundation.lazy.LazyListState() }

    val isDetailView = state.selectedGroup != null

    // System back: from a group detail sub-screen return to the main grid;
    // on the main grid close the sheet. Dialogs inside the sheet handle their
    // own back via onDismissRequest (registered later, so they win).
    BackHandler(enabled = isDetailView) {
        viewModel.selectGroup(null)
    }
    BackHandler(enabled = !isDetailView) {
        onDismiss()
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    if (isDetailView) {
                        Text(state.selectedGroup ?: "")
                    } else {
                        Text(stringResource(R.string.favorites))
                    }
                },
                navigationIcon = {
                    IconButton(onClick = {
                        if (isDetailView) {
                            viewModel.selectGroup(null)
                        } else {
                            onDismiss()
                        }
                    }) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = stringResource(R.string.back))
                    }
                },
                actions = {
                    if (!isDetailView) {
                        IconButton(onClick = { showAddGroupDialog = true }) {
                            Icon(Icons.Default.Add, contentDescription = stringResource(R.string.add_group))
                        }
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = MaterialTheme.colorScheme.surface
                )
            )
        },
        snackbarHost = { SnackbarHost(snackbarHostState) }
    ) { padding ->
        if (state.groups.isEmpty()) {
            // Empty state
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .padding(32.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.Center
            ) {
                Icon(
                    imageVector = Icons.Default.Favorite,
                    contentDescription = null,
                    modifier = Modifier.padding(bottom = 16.dp),
                    tint = MaterialTheme.colorScheme.onSurfaceVariant
                )
                Text(
                    text = stringResource(R.string.no_favorites_yet),
                    style = MaterialTheme.typography.titleMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                Text(
                    text = stringResource(R.string.favorites_empty_hint),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                Spacer(modifier = Modifier.height(16.dp))
                TextButton(onClick = { showAddMapLocDialog = true }) {
                    Icon(Icons.Default.MyLocation, contentDescription = null, modifier = Modifier.padding(end = 4.dp))
                    Text(stringResource(R.string.add_current_location))
                }
            }
        } else if (isDetailView) {
            // Group detail view
            val groupName = state.selectedGroup ?: return@Scaffold
            val favs = state.groups[groupName] ?: emptyList()

            // Scroll to target favorite when navigating from chip bar
            LaunchedEffect(targetScrollFavName) {
                targetScrollFavName?.let { targetName ->
                    val index = favs.indexOfFirst { it.name == targetName }
                    if (index >= 0) {
                        groupDetailListState.animateScrollToItem(index + 1) // +1 for header
                    }
                    targetScrollFavName = null
                }
            }

            GroupDetailList(
                groupName = groupName,
                favorites = favs,
                listState = groupDetailListState,
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding),
                onAddFavorite = { showAddFavDialog = groupName },
                onFavoriteClick = onFavoriteClick,
                onDelete = { showDeleteFavDialog = groupName to it.name },
                onRename = { showRenameFavDialog = groupName to it.name },
                onToggleStar = { viewModel.toggleStar(groupName, it.name) },
                onReorder = { favName, newIndex -> viewModel.moveFavorite(groupName, favName, newIndex) },
                // Moving needs somewhere to move into: with a single group the row
                // does not offer the action at all.
                canMoveToOtherGroups = state.groups.size > 1,
                onMoveToGroup = { moveFavDialog = groupName to it.name }
            )
        } else {
            // Group grid view with search
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
            ) {
                // Starred chip bar
                if (state.starredFavorites.isNotEmpty()) {
                    StarredChipBar(
                        starredFavorites = state.starredFavorites,
                        onChipClick = { groupName, fav ->
                            onDismiss()
                            onChipRouteTo(fav)
                        },
                        onReorder = { groupName, favName, newIndex ->
                            viewModel.moveStarred(groupName, favName, newIndex)
                        }
                    )
                }

                // Search bar
                OutlinedTextField(
                    value = state.searchQuery,
                    onValueChange = { viewModel.onSearchQueryChange(it) },
                    placeholder = { Text(stringResource(R.string.search_favorites)) },
                    leadingIcon = {
                        Icon(Icons.Default.Search, contentDescription = null)
                    },
                    singleLine = true,
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 16.dp, vertical = 8.dp)
                )

                // Quick action: add current map location
                TextButton(
                    onClick = { showAddMapLocDialog = true },
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 16.dp, vertical = 4.dp)
                ) {
                    Icon(Icons.Default.MyLocation, contentDescription = null, modifier = Modifier.padding(end = 4.dp))
                    Text(stringResource(R.string.add_current_location))
                }

                if (state.searchQuery.isNotEmpty()) {
                    // Search results view. Groups are listed in the stored order, like
                    // the grid (spec group-ordering).
                    val searchResults = orderedGroupNames(state.groupOrder, state.groups.keys)
                        .mapNotNull { groupName ->
                            val matches = state.groups[groupName]
                                .orEmpty()
                                .filter { it.name.contains(state.searchQuery, ignoreCase = true) }
                            if (matches.isEmpty()) null else groupName to matches
                        }

                    if (searchResults.isEmpty()) {
                        Box(
                            modifier = Modifier
                                .fillMaxSize()
                                .padding(32.dp),
                            contentAlignment = Alignment.Center
                        ) {
                            Text(
                                text = stringResource(R.string.no_favorites_match),
                                style = MaterialTheme.typography.bodyLarge,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    } else {
                        LazyColumn(modifier = Modifier.fillMaxSize()) {
                            searchResults.forEach { (groupName, favs) ->
                                item(key = "search_header_$groupName") {
                                    Text(
                                        text = groupName,
                                        style = MaterialTheme.typography.titleSmall,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                                        modifier = Modifier.padding(horizontal = 16.dp, vertical = 8.dp)
                                    )
                                }
                                items(favs, key = { "search_fav_${groupName}_${it.name}" }) { fav ->
                                    FavoriteItem(
                                        favorite = fav,
                                        isStarred = fav.attributes["starred"] == "true",
                                        onClick = { onFavoriteClick(fav) },
                                        onDelete = { showDeleteFavDialog = groupName to fav.name },
                                        onRename = { showRenameFavDialog = groupName to fav.name },
                                        onToggleStar = { viewModel.toggleStar(groupName, fav.name) }
                                    )
                                }
                            }
                        }
                    }
                } else {
                    // Group grid (spec group-ordering — the stored order; spec
                    // group-grid-display — drag-and-drop reordering)
                    GroupGrid(
                        groupOrder = state.groupOrder,
                        groups = state.groups,
                        groupColors = state.groupColors,
                        onOpenGroup = { groupName -> viewModel.selectGroup(groupName) },
                        onRename = { showRenameGroupDialog = it },
                        onDelete = { showDeleteGroupDialog = it },
                        onSetColor = { showColorPickerGroup = it },
                        onReorder = { groupName, newIndex ->
                            viewModel.moveGroup(groupName, newIndex)
                        },
                        modifier = Modifier.fillMaxSize()
                    )
                }
            }
        }
    }

    // ---- Dialogs ----

    moveFavDialog?.let { (sourceGroup, favName) ->
        MoveFavoriteToGroupDialog(
            favoriteName = favName,
            candidateGroups = orderedGroupNames(state.groupOrder, state.groups.keys)
                .filter { it != sourceGroup },
            onConfirm = { targetGroup ->
                // The append index is read before the move: for a group that does not
                // exist yet it is 0, which appends into the empty destination.
                val newIndex = state.groups[targetGroup]?.size ?: 0
                viewModel.moveFavoriteToGroup(sourceGroup, favName, targetGroup, newIndex)
                moveFavDialog = null
            },
            onDismiss = { moveFavDialog = null }
        )
    }

    if (showAddGroupDialog) {
        TextFieldDialog(
            title = stringResource(R.string.new_group_title),
            label = stringResource(R.string.group_name),
            onConfirm = { name ->
                viewModel.addGroup(name)
                showAddGroupDialog = false
            },
            onDismiss = { showAddGroupDialog = false }
        )
    }

    showDeleteGroupDialog?.let { groupName ->
        AlertDialog(
            onDismissRequest = { showDeleteGroupDialog = null },
            title = { Text(stringResource(R.string.delete_group_confirm)) },
            text = { Text(stringResource(R.string.delete_group_confirm_text, groupName)) },
            confirmButton = {
                TextButton(onClick = {
                    viewModel.deleteGroup(groupName)
                    showDeleteGroupDialog = null
                }) {
                    Text(stringResource(R.string.delete), color = MaterialTheme.colorScheme.error)
                }
            },
            dismissButton = {
                TextButton(onClick = { showDeleteGroupDialog = null }) {
                    Text(stringResource(R.string.cancel))
                }
            }
        )
    }

    showRenameGroupDialog?.let { groupName ->
        TextFieldDialog(
            title = stringResource(R.string.rename_group),
            label = stringResource(R.string.new_name),
            initialValue = groupName,
            onConfirm = { newName ->
                if (newName.isNotEmpty() && newName != groupName) {
                    viewModel.renameGroup(groupName, newName)
                }
                showRenameGroupDialog = null
            },
            onDismiss = { showRenameGroupDialog = null }
        )
    }

    showAddFavDialog?.let { groupName ->
        AddFavoriteDialog(
            groupName = groupName,
            onConfirm = { name, lat, lon ->
                viewModel.addFavorite(groupName, name, lat, lon)
                showAddFavDialog = null
            },
            onDismiss = { showAddFavDialog = null }
        )
    }

    showDeleteFavDialog?.let { (groupName, favName) ->
        AlertDialog(
            onDismissRequest = { showDeleteFavDialog = null },
            title = { Text(stringResource(R.string.delete_favorite_confirm)) },
            text = { Text(stringResource(R.string.delete_favorite_confirm_text, favName, groupName)) },
            confirmButton = {
                TextButton(onClick = {
                    viewModel.deleteFavorite(groupName, favName)
                    showDeleteFavDialog = null
                }) {
                    Text(stringResource(R.string.delete), color = MaterialTheme.colorScheme.error)
                }
            },
            dismissButton = {
                TextButton(onClick = { showDeleteFavDialog = null }) {
                    Text(stringResource(R.string.cancel))
                }
            }
        )
    }

    showRenameFavDialog?.let { (groupName, oldName) ->
        TextFieldDialog(
            title = stringResource(R.string.rename_favorite),
            label = stringResource(R.string.new_name),
            initialValue = oldName,
            onConfirm = { newName ->
                if (newName.isNotEmpty() && newName != oldName) {
                    viewModel.renameFavorite(groupName, oldName, newName)
                }
                showRenameFavDialog = null
            },
            onDismiss = { showRenameFavDialog = null }
        )
    }

    showColorPickerGroup?.let { groupName ->
        ColorPickerDialog(
            currentColor = state.groupColors[groupName],
            onColorSelected = { colorHex ->
                viewModel.setGroupColor(groupName, colorHex)
                showColorPickerGroup = null
            },
            onDismiss = { showColorPickerGroup = null }
        )
    }

    if (showAddMapLocDialog) {
        val newLocationGroup = stringResource(R.string.new_location_group)
        val favoritesLabel = stringResource(R.string.favorites)
        AddFavoriteDialog(
            groupName = newLocationGroup,
            initialLat = mapCenterLat,
            initialLon = mapCenterLon,
            onConfirm = { name, lat, lon ->
                val group = orderedGroupNames(state.groupOrder, state.groups.keys).firstOrNull()
                    ?: favoritesLabel
                viewModel.addFavorite(group, name, lat, lon)
                showAddMapLocDialog = false
            },
            onDismiss = { showAddMapLocDialog = false }
        )
    }
}

@Composable
internal fun GroupDetailList(
    groupName: String,
    favorites: List<FavoriteLocation>,
    listState: LazyListState,
    modifier: Modifier = Modifier,
    onAddFavorite: () -> Unit,
    onFavoriteClick: (FavoriteLocation) -> Unit,
    onDelete: (FavoriteLocation) -> Unit,
    onRename: (FavoriteLocation) -> Unit,
    onToggleStar: (FavoriteLocation) -> Unit,
    onReorder: (favName: String, newIndex: Int) -> Unit,
    canMoveToOtherGroups: Boolean = false,
    onMoveToGroup: (FavoriteLocation) -> Unit = {}
) {
    // Working copy owned by this composable: the drag reorders this list, the
    // store is only told about the position the favorite ends up in.
    var workingFavorites by remember(groupName) { mutableStateOf(favorites) }

    // A drag end records the intended position here. The effect below commits
    // it while the sheet is still composed, so a sheet dismissed mid-drag
    // (back gesture) cancels the commit instead of writing a half-dragged order.
    var pendingReorder by remember(groupName) { mutableStateOf<Pair<String, Int>?>(null) }

    val reorderableState = rememberReorderableLazyListState(listState) { from, to ->
        // The list starts with the "Add favorite" header item, which is not
        // reorderable, so the library's indices are off by one.
        workingFavorites = FavoriteOrder.move(
            favorites = workingFavorites,
            fromIndex = FavoriteOrder.favoriteIndex(from.index),
            toIndex = FavoriteOrder.favoriteIndex(to.index)
        )
    }

    // Re-sync from the stored order whenever nothing is being dragged.
    LaunchedEffect(favorites, reorderableState.isAnyItemDragging) {
        if (!reorderableState.isAnyItemDragging) {
            workingFavorites = favorites
        }
    }

    LaunchedEffect(pendingReorder) {
        pendingReorder?.let { (favName, newIndex) ->
            pendingReorder = null
            onReorder(favName, newIndex)
        }
    }

    LazyColumn(
        state = listState,
        modifier = modifier
    ) {
        item(key = "add_favorite_$groupName") {
            TextButton(
                onClick = onAddFavorite,
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp, vertical = 4.dp)
            ) {
                Icon(Icons.Default.Add, contentDescription = null, modifier = Modifier.padding(end = 4.dp))
                Text(stringResource(R.string.add_favorite))
            }
            HorizontalDivider()
        }

        if (workingFavorites.isEmpty()) {
            item(key = "empty_$groupName") {
                Text(
                    text = stringResource(R.string.no_favorites_in_group),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(32.dp)
                )
            }
        } else {
            items(workingFavorites, key = { "fav_${groupName}_${it.name}" }) { fav ->
                ReorderableItem(
                    state = reorderableState,
                    key = "fav_${groupName}_${fav.name}"
                ) { isDragging ->
                    FavoriteItem(
                        favorite = fav,
                        isStarred = fav.attributes["starred"] == "true",
                        isDragging = isDragging,
                        onClick = { onFavoriteClick(fav) },
                        onDelete = { onDelete(fav) },
                        onRename = { onRename(fav) },
                        onToggleStar = { onToggleStar(fav) },
                        onMoveToGroup = if (canMoveToOtherGroups) {
                            { onMoveToGroup(fav) }
                        } else {
                            null
                        },
                        dragHandle = {
                            Icon(
                                imageVector = Icons.Default.DragHandle,
                                contentDescription = stringResource(R.string.reorder_favorite),
                                tint = MaterialTheme.colorScheme.onSurfaceVariant,
                                modifier = Modifier
                                    .size(40.dp)
                                    .longPressDraggableHandle(
                                        onDragStopped = {
                                            // WYSIWYG: persist the position the favorite
                                            // ended up in, unless nothing changed.
                                            FavoriteOrder.commitIndex(
                                                working = workingFavorites,
                                                stored = favorites,
                                                favName = fav.name
                                            )?.let { newIndex ->
                                                pendingReorder = fav.name to newIndex
                                            }
                                        }
                                    )
                            )
                        }
                    )
                }
            }
        }
    }
}

@Composable
private fun GroupCard(
    groupName: String,
    favCount: Int,
    colorHex: String? = null,
    isDragging: Boolean = false,
    onClick: () -> Unit,
    onRename: () -> Unit,
    onDelete: () -> Unit,
    onSetColor: () -> Unit = {},
    dragHandle: (@Composable () -> Unit)? = null
) {
    var showMenu by remember { mutableStateOf(false) }

    val cardColor = colorHex?.let {
        try {
            Color(android.graphics.Color.parseColor(it))
        } catch (_: Exception) {
            null
        }
    }

    Card(
        modifier = Modifier
            .fillMaxWidth()
            .background(
                if (isDragging) MaterialTheme.colorScheme.surfaceVariant else Color.Transparent
            ),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
    ) {
        Box(modifier = Modifier.fillMaxWidth()) {
            // Gradient overlay when color assigned
            if (cardColor != null) {
                Box(
                    modifier = Modifier
                        .matchParentSize()
                        .background(
                            Brush.verticalGradient(
                                colors = listOf(
                                    cardColor.copy(alpha = 0.18f),
                                    cardColor.copy(alpha = 0.06f)
                                )
                            )
                        )
                )
            }
            // Content
            Row(
                modifier = Modifier.fillMaxWidth().padding(12.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                // The drag handle sits outside the tap target: a clickable ancestor
                // cancels the handle's long press, so the handle must not live inside
                // it (spec group-grid-display — drag reorders, tap opens).
                dragHandle?.invoke()

                Column(
                    modifier = Modifier
                        .weight(1f)
                        .clickable(onClick = onClick)
                ) {
                    Text(
                        text = groupName,
                        style = MaterialTheme.typography.titleMedium,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                    Spacer(modifier = Modifier.height(4.dp))
                    Text(
                        text = pluralStringResource(R.plurals.favorite_count, favCount, favCount),
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }

                // Menu button on the trailing edge
                Box {
                    IconButton(onClick = { showMenu = true }) {
                        Icon(Icons.Default.MoreVert, contentDescription = stringResource(R.string.group_options))
                    }
                    DropdownMenu(
                        expanded = showMenu,
                        onDismissRequest = { showMenu = false }
                    ) {
                        DropdownMenuItem(
                            text = { Text(stringResource(R.string.set_color)) },
                            onClick = {
                                showMenu = false
                                onSetColor()
                            },
                            leadingIcon = {
                                Icon(
                                    Icons.Default.Favorite,
                                    contentDescription = null
                                )
                            }
                        )
                        DropdownMenuItem(
                            text = { Text(stringResource(R.string.rename)) },
                            onClick = {
                                showMenu = false
                                onRename()
                            },
                            leadingIcon = {
                                Icon(Icons.Default.Create, contentDescription = null)
                            }
                        )
                        DropdownMenuItem(
                            text = { Text(stringResource(R.string.delete), color = MaterialTheme.colorScheme.error) },
                            onClick = {
                                showMenu = false
                                onDelete()
                            },
                            leadingIcon = {
                                Icon(
                                    Icons.Default.Delete,
                                    contentDescription = null,
                                    tint = MaterialTheme.colorScheme.error
                                )
                            }
                        )
                    }
                }
            }
        }
    }
}

/**
 * The group grid (spec `group-ordering` — the stored order; spec `group-grid-display`
 * — drag-and-drop reordering).
 *
 * The sequence comes from [groupOrder], its own channel, not from [groups]' iteration
 * order: a reorder leaves the map contents equal, so the map flow may not re-emit.
 * The drag keeps a working copy of the order and commits only the position the card
 * was released at, the same shape as [GroupDetailList], so a sheet dismissed mid-drag
 * writes nothing and a drag that ends where it started writes nothing.
 */
@Composable
internal fun GroupGrid(
    groupOrder: List<String>,
    groups: Map<String, List<FavoriteLocation>>,
    groupColors: Map<String, String>,
    onOpenGroup: (String) -> Unit,
    onRename: (String) -> Unit,
    onDelete: (String) -> Unit,
    onSetColor: (String) -> Unit,
    onReorder: (groupName: String, newIndex: Int) -> Unit,
    modifier: Modifier = Modifier
) {
    val ordered = orderedGroupNames(groupOrder, groups.keys)
    val gridState = rememberLazyGridState()

    // Working copy owned by this composable: the drag reorders this list, the store
    // is only told about the position the card ends up in.
    var workingOrder by remember { mutableStateOf(ordered) }

    // A drag end records the intended position here. The effect below commits it
    // while the sheet is still composed, so a sheet dismissed mid-drag cancels the
    // commit instead of writing a half-dragged order.
    var pendingReorder by remember { mutableStateOf<Pair<String, Int>?>(null) }

    val reorderableState = rememberReorderableLazyGridState(gridState) { from, to ->
        // The grid has no leading item, so a cell index is a group-order index.
        workingOrder = GroupOrder.move(workingOrder, fromIndex = from.index, toIndex = to.index)
    }

    // Re-sync from the stored order whenever nothing is being dragged.
    LaunchedEffect(ordered, reorderableState.isAnyItemDragging) {
        if (!reorderableState.isAnyItemDragging) {
            workingOrder = ordered
        }
    }

    LaunchedEffect(pendingReorder) {
        pendingReorder?.let { (groupName, newIndex) ->
            pendingReorder = null
            onReorder(groupName, newIndex)
        }
    }

    LazyVerticalGrid(
        columns = GridCells.Adaptive(minSize = 140.dp),
        state = gridState,
        contentPadding = PaddingValues(horizontal = 12.dp, vertical = 4.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp),
        modifier = modifier
    ) {
        items(workingOrder, key = { "group_$it" }) { groupName ->
            ReorderableItem(state = reorderableState, key = "group_$groupName") { isDragging ->
                GroupCard(
                    groupName = groupName,
                    favCount = groups[groupName]?.size ?: 0,
                    colorHex = groupColors[groupName],
                    isDragging = isDragging,
                    onClick = { onOpenGroup(groupName) },
                    onRename = { onRename(groupName) },
                    onDelete = { onDelete(groupName) },
                    onSetColor = { onSetColor(groupName) },
                    dragHandle = {
                        Icon(
                            imageVector = Icons.Default.DragHandle,
                            contentDescription = stringResource(R.string.reorder_group),
                            tint = MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier
                                .size(40.dp)
                                .longPressDraggableHandle(
                                    onDragStopped = {
                                        // WYSIWYG: persist the position the card ended
                                        // up in, unless nothing changed.
                                        GroupOrder.commitIndex(
                                            working = workingOrder,
                                            stored = ordered,
                                            groupName = groupName
                                        )?.let { newIndex ->
                                            pendingReorder = groupName to newIndex
                                        }
                                    }
                                )
                        )
                    }
                )
            }
        }
    }
}

@Composable
internal fun FavoriteItem(
    favorite: FavoriteLocation,
    isStarred: Boolean = false,
    isDragging: Boolean = false,
    onClick: () -> Unit,
    onDelete: () -> Unit,
    onRename: () -> Unit,
    onToggleStar: () -> Unit = {},
    onMoveToGroup: (() -> Unit)? = null,
    dragHandle: (@Composable () -> Unit)? = null
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .background(
                if (isDragging) MaterialTheme.colorScheme.surfaceVariant else Color.Transparent
            )
            .padding(horizontal = 16.dp, vertical = 4.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        dragHandle?.invoke()
        // The tap target is the content area, not the whole row: a clickable
        // ancestor cancels the drag handle's long press, so the handle must live
        // outside it (spec fav-management-ui — drag reorders, tap opens).
        Column(
            modifier = Modifier
                .weight(1f)
                .clickable(onClick = onClick)
        ) {
            Text(
                text = favorite.name,
                style = MaterialTheme.typography.bodyLarge
            )
            Text(
                text = formatCoordinatePair(favorite.lat, favorite.lon),
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
        }
        IconButton(onClick = onToggleStar) {
            Icon(
                imageVector = if (isStarred) Icons.Default.Star else Icons.Default.StarBorder,
                contentDescription = if (isStarred) stringResource(R.string.unstar) else stringResource(R.string.star),
                tint = if (isStarred) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurfaceVariant
            )
        }
        IconButton(onClick = onRename) {
            Icon(Icons.Default.Create, contentDescription = stringResource(R.string.rename))
        }
        IconButton(onClick = onDelete) {
            Icon(
                Icons.Default.Delete,
                contentDescription = stringResource(R.string.delete),
                tint = MaterialTheme.colorScheme.error
            )
        }
        // The row already carries star, rename, delete and the drag handle, so the
        // move lives behind a compact overflow menu (as on the group card) instead
        // of taking a fifth slot on the row.
        if (onMoveToGroup != null) {
            var menuOpen by remember { mutableStateOf(false) }
            Box {
                IconButton(
                    onClick = { menuOpen = true },
                    modifier = Modifier.size(40.dp)
                ) {
                    Icon(
                        Icons.Default.MoreVert,
                        contentDescription = stringResource(R.string.favorite_options)
                    )
                }
                DropdownMenu(expanded = menuOpen, onDismissRequest = { menuOpen = false }) {
                    DropdownMenuItem(
                        text = { Text(stringResource(R.string.move_favorite_to_group)) },
                        onClick = {
                            menuOpen = false
                            onMoveToGroup()
                        }
                    )
                }
            }
        }
    }
}

@Composable
private fun MoveFavoriteToGroupDialog(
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
private fun TextFieldDialog(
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
private fun ColorPickerDialog(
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
