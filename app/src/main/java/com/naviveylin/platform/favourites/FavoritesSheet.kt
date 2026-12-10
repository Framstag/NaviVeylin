package com.naviveylin.platform.favourites

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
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
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyGridState
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.grid.rememberLazyGridState
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Add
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
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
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
import com.naviveylin.core.runtime.orderedGroupNames
import com.naviveylin.feature.favourites.FavoriteOrder
import com.naviveylin.feature.favourites.GroupOrder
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
            FavoritesEmptyState(padding = padding, onAddMapLocation = { showAddMapLocDialog = true })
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
            FavoritesGridView(
                state = state,
                viewModel = viewModel,
                padding = padding,
                onDismiss = onDismiss,
                onChipRouteTo = onChipRouteTo,
                onFavoriteClick = onFavoriteClick,
                onAddMapLocation = { showAddMapLocDialog = true },
                onDeleteFavorite = { group, fav -> showDeleteFavDialog = group to fav },
                onRenameFavorite = { group, fav -> showRenameFavDialog = group to fav },
                onRenameGroup = { showRenameGroupDialog = it },
                onDeleteGroup = { showDeleteGroupDialog = it },
                onSetGroupColor = { showColorPickerGroup = it }
            )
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

/**
 * What an account with no favourites shows: how to add the first one, and the button that does it from the map's
 * own centre.
 */
@Composable
private fun FavoritesEmptyState(padding: PaddingValues, onAddMapLocation: () -> Unit) {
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
        TextButton(onClick = onAddMapLocation) {
            Icon(Icons.Default.MyLocation, contentDescription = null, modifier = Modifier.padding(end = 4.dp))
            Text(stringResource(R.string.add_current_location))
        }
    }
}

/**
 * The favourites overview: the starred chip bar, the search field, and then either the matching favourites or the
 * group grid.
 */
@Composable
private fun FavoritesGridView(
    state: FavoritesUiState,
    viewModel: FavoritesViewModel,
    padding: PaddingValues,
    onDismiss: () -> Unit,
    onChipRouteTo: (FavoriteLocation) -> Unit,
    onFavoriteClick: (FavoriteLocation) -> Unit,
    onAddMapLocation: () -> Unit,
    onDeleteFavorite: (String, String) -> Unit,
    onRenameFavorite: (String, String) -> Unit,
    onRenameGroup: (String) -> Unit,
    onDeleteGroup: (String) -> Unit,
    onSetGroupColor: (String) -> Unit
) {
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
            onClick = onAddMapLocation,
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp, vertical = 4.dp)
        ) {
            Icon(Icons.Default.MyLocation, contentDescription = null, modifier = Modifier.padding(end = 4.dp))
            Text(stringResource(R.string.add_current_location))
        }

        if (state.searchQuery.isNotEmpty()) {
            FavoriteSearchResults(
                state = state,
                viewModel = viewModel,
                onFavoriteClick = onFavoriteClick,
                onDeleteFavorite = onDeleteFavorite,
                onRenameFavorite = onRenameFavorite
            )
        } else {
            // Group grid (spec group-ordering — the stored order; spec
            // group-grid-display — drag-and-drop reordering)
            GroupGrid(
                groupOrder = state.groupOrder,
                groups = state.groups,
                groupColors = state.groupColors,
                onOpenGroup = { groupName -> viewModel.selectGroup(groupName) },
                onRename = onRenameGroup,
                onDelete = onDeleteGroup,
                onSetColor = onSetGroupColor,
                onReorder = { groupName, newIndex ->
                    viewModel.moveGroup(groupName, newIndex)
                },
                modifier = Modifier.fillMaxSize()
            )
        }
    }
}

/**
 * The favourites a search query matches, grouped in the stored order (spec group-ordering), or the notice that
 * nothing matches.
 */
@Composable
private fun FavoriteSearchResults(
    state: FavoritesUiState,
    viewModel: FavoritesViewModel,
    onFavoriteClick: (FavoriteLocation) -> Unit,
    onDeleteFavorite: (String, String) -> Unit,
    onRenameFavorite: (String, String) -> Unit
) {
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
        return
    }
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
                    onDelete = { onDeleteFavorite(groupName, fav.name) },
                    onRename = { onRenameFavorite(groupName, fav.name) },
                    onToggleStar = { viewModel.toggleStar(groupName, fav.name) }
                )
            }
        }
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
