package com.naviveylin.ui

import androidx.compose.runtime.Composable
import com.naviveylin.platform.mapmanager.MapManagerScreen as PlatformMapManagerScreen

/**
 * Shell entry point for the map manager screen.
 *
 * The navigation graph is a feature package, and a feature may name only one platform package. The screen
 * itself belongs to `platform/mapmanager`; this wrapper lets the graph name `ui` instead and keeps the
 * hosting rule satisfied.
 */
@Composable
fun MapManagerScreen(
    onBack: () -> Unit,
    onMapSelected: (String) -> Unit = {}
) {
    PlatformMapManagerScreen(onBack = onBack, onMapSelected = onMapSelected)
}