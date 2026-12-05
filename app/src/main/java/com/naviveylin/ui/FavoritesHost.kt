package com.naviveylin.ui

import androidx.compose.runtime.Composable
import androidx.hilt.navigation.compose.hiltViewModel
import com.framstag.libosmscout.client.FavoriteLocation
import com.naviveylin.platform.favourites.FavoritesSheet as PlatformFavoritesSheet
import com.naviveylin.platform.favourites.FavoritesViewModel as PlatformFavoritesViewModel

typealias FavoritesViewModel = PlatformFavoritesViewModel

@Composable
fun FavoritesSheet(
    mapCenterLat: Double,
    mapCenterLon: Double,
    onDismiss: () -> Unit,
    onFavoriteClick: (FavoriteLocation) -> Unit = {},
    onChipRouteTo: (FavoriteLocation) -> Unit = {},
    viewModel: FavoritesViewModel = hiltViewModel()
) {
    PlatformFavoritesSheet(
        mapCenterLat = mapCenterLat,
        mapCenterLon = mapCenterLon,
        onDismiss = onDismiss,
        onFavoriteClick = onFavoriteClick,
        onChipRouteTo = onChipRouteTo,
        viewModel = viewModel
    )
}
