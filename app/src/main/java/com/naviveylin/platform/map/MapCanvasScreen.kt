package com.naviveylin.platform.map

import androidx.compose.foundation.Canvas
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.zIndex
import androidx.hilt.navigation.compose.hiltViewModel
import com.naviveylin.navigation.NavigationViewModel
import com.naviveylin.ui.route.RoutePanel
import com.naviveylin.ui.route.RoutePanelViewModel
import com.naviveylin.core.port.CarSessionPresence
import com.naviveylin.R
import com.naviveylin.mapstate.MapCanvasViewModel


internal const val MAP_CANVAS_SCREEN_TAG = "MapCanvasScreen"

/**
 * The phone map screen's overlay layer stack (spec: map-canvas-screen — Phone map overlay layer
 * stack).
 *
 * The screen composes its content in these bands, and the band is the only thing that decides the
 * stacking: a band's [z] value is the `Modifier.zIndex` of the layer wrapper that holds the band's
 * elements, so an element's depth follows from the band it is composed in and never from where its
 * composable happens to sit in the file. [tag] names the band in UI dumps and tests.
 *
 * Order, back to front: [MAP] < [CHROME] < [MENU] < [MODAL] < [SNACKBAR]. The values are spaced by
 * ten so a band can be inserted later without renumbering. The rule itself, for the UI side, is
 * `guidelines/UI.md` §11 (phone overlay layering).
 */
internal enum class MapLayer(val z: Float, val tag: String) {
    /** Canvas bitmap, analysed-route highlight, GPS marker, loading and error state. */
    MAP(0f, "map-layer-map"),

    /**
     * The on-map elements that belong to the map: compass, speed widget, zoom controls,
     * re-center button, street-name pill, turn card, routing status card, OSM attribution and
     * car-session indicator.
     */
    CHROME(10f, "map-layer-chrome"),

    /** The map menu scrim and panel — above the chrome, so no on-map element shows over it. */
    MENU(20f, "map-layer-menu"),

    /**
     * The surfaces that open over the map: search dialog, location details, favorites sheet,
     * route-planning session surface and navigation details.
     */
    MODAL(30f, "map-layer-modal"),

    /** Snackbar messages — frontmost band of this screen. */
    SNACKBAR(40f, "map-layer-snackbar");

    companion object {
        /** Every band, back to front. */
        val backToFront: List<MapLayer> = entries.toList()
    }
}

@Composable
fun MapCanvasScreen(
    mapPath: String,
    onNavigateToMapManager: () -> Unit = {},
    viewModel: MapCanvasViewModel = hiltViewModel(),
    routePanelViewModel: RoutePanelViewModel = hiltViewModel(),
    navigationViewModel: NavigationViewModel = hiltViewModel(),
    carSessionPresence: CarSessionPresence = rememberCarSessionPresence()
) {

    MapCanvasScreenContent(
        mapPath = mapPath,
        onNavigateToMapManager = onNavigateToMapManager,
        viewModel = viewModel,
        routePanelViewModel = routePanelViewModel,
        navigationViewModel = navigationViewModel,
        carSessionPresence = carSessionPresence
    )
}
