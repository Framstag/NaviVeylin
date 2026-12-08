package com.naviveylin.auto.map

import androidx.car.app.CarContext
import com.naviveylin.core.port.NavigationViewModel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.StateFlow
import com.naviveylin.auto.host.armScreenPush
import com.naviveylin.auto.navigation.FreeDrivingScreen
import com.naviveylin.auto.favourites.FavoritesScreen
import com.naviveylin.auto.search.PoiSearchScreen
import com.naviveylin.auto.search.SearchHistoryScreen
import com.naviveylin.auto.settings.DiagnosticsScreen
import com.naviveylin.auto.settings.AboutScreen

/**
 * The tap of one menu entry, as the host delivers it (spec: auto-map-layout — Content box acts as
 * the app menu; design D6, issue #1112).
 *
 * Every push leaves through [armScreenPush] on the caller's own scope, so a failing push is a
 * logged no-op instead of a fault on the host's click path (spec: car-host-fault-isolation — No
 * fault escapes into the host path). The same dispatcher serves the menu and its pages, so a row
 * pushed from page 3 opens what the same row on page 0 opens.
 *
 * The degraded notice carries no click: it is a state statement ([MapMenuMapper.MenuEntry.enabled]
 * is false), so its action is the empty one and a defensive tap does nothing.
 */
internal fun menuEntryAction(
    entry: MapMenuMapper.MenuEntry,
    carContext: CarContext,
    scope: CoroutineScope,
    navigationViewModel: NavigationViewModel,
    resolvedDark: StateFlow<Boolean>
): () -> Unit = when (entry) {
    MapMenuMapper.MenuEntry.MAP_UNAVAILABLE -> ({})
    MapMenuMapper.MenuEntry.FREE_DRIVING -> {
        {
            armScreenPush(carContext, scope, "FreeDrivingScreen") {
                FreeDrivingScreen(carContext, resolvedDark)
            }
        }
    }
    MapMenuMapper.MenuEntry.ALL_FAVORITES -> {
        {
            armScreenPush(carContext, scope, "FavoritesScreen") {
                FavoritesScreen(carContext, navigationViewModel)
            }
        }
    }
    MapMenuMapper.MenuEntry.POI_SEARCH -> {
        {
            armScreenPush(carContext, scope, "PoiSearchScreen") {
                PoiSearchScreen(carContext, navigationViewModel)
            }
        }
    }
    MapMenuMapper.MenuEntry.SEARCH_HISTORY -> {
        {
            armScreenPush(carContext, scope, "SearchHistoryScreen") {
                SearchHistoryScreen(carContext, navigationViewModel)
            }
        }
    }
    MapMenuMapper.MenuEntry.DIAGNOSTICS -> {
        {
            armScreenPush(carContext, scope, "DiagnosticsScreen") {
                DiagnosticsScreen(carContext)
            }
        }
    }
    MapMenuMapper.MenuEntry.ABOUT -> {
        {
            armScreenPush(carContext, scope, "AboutScreen") {
                AboutScreen(carContext)
            }
        }
    }
}