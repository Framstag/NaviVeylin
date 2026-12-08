package com.naviveylin.auto.map

import androidx.car.app.CarContext
import com.naviveylin.core.port.NavigationViewModel
import androidx.car.app.Screen
import androidx.car.app.model.Template
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import com.naviveylin.auto.host.carScreenScope
import com.naviveylin.auto.host.CarListCapacityReader
import com.naviveylin.auto.host.enableBackNavigation
import com.naviveylin.auto.host.carListTemplate
import com.naviveylin.auto.host.armScreenPush

/**
 * One page of the car map menu, opened by the menu's page row (spec: car-list-row-limit — Items
 * beyond the capacity stay reachable / The final row opens the next page; spec: auto-map-layout —
 * Content box acts as the app menu; design D2/D3/D4/D6, issue #1112).
 *
 * The page is **a slice of the same ordered sequence** the root menu shows: it takes the entry list
 * from [MapMenuMapper] with the map's degradation forwarded, so page `n` begins with the first entry
 * page `n-1` did not show and no entry appears twice. Its rows push through the same
 * [menuEntryAction] dispatcher, so a destination reached from page 3 is the one reached from page 0.
 *
 * The capacity is the screen's own read of the host ([CarListCapacityReader]) — every screen asks for
 * itself, and the read runs off the host thread — with the library default until the answer arrives,
 * so the first template is already bounded.
 */
class MenuPageScreen(
    carContext: CarContext,
    private val navigationViewModel: NavigationViewModel,
    /** Zero-based index of the menu page this screen shows; the root menu is page 0. */
    private val page: Int,
    private val resolvedDark: StateFlow<Boolean>,
    /** Whether the map was degraded when this page was opened: keeps the sequence identical. */
    private val mapUnavailable: Boolean = false,
    private val backgroundDispatcher: CoroutineDispatcher = Dispatchers.Default
) : Screen(carContext) {

    private val scope = carScreenScope("MenuPageScreen")

    /** The row capacity this page presents (spec: `car-list-row-limit`; design D2). */
    private var rowCapacity: Int = CarListCapacityReader.LIBRARY_DEFAULT

    init {
        // The way back to the page that opened this one is the host's own back affordance (spec:
        // car-list-row-limit — Back navigation returns to the previous page; design D4).
        enableBackNavigation()
        lifecycle.addObserver(object : DefaultLifecycleObserver {
            override fun onStart(owner: LifecycleOwner) {
                // The capacity is asked once per started period and cached in a field; the template
                // builder never queries the host (design D2 — the read belongs off the host thread,
                // and every screen asks for itself: spec `car-list-row-limit` — Capacity is re-read
                // per screen).
                readRowCapacity()
            }
            override fun onDestroy(owner: LifecycleOwner) {
                // Cancel the screen's own scope (row pushes, the capacity read) so its work does not
                // outlive the screen either.
                scope.cancel()
            }
        })
    }

    /**
     * Ask the host for this page's row capacity, off the host thread, and re-render with the answer
     * (spec: `car-list-row-limit` — A car list never presents more rows than the host displays; design
     * D2). A host below car API 2, a host whose query fails and an unusable answer all take the
     * library's default instead ([CarListCapacityReader]).
     */
    private fun readRowCapacity() {
        scope.launch {
            val capacity = withContext(backgroundDispatcher) { CarListCapacityReader.read(carContext) }
            if (capacity != rowCapacity) {
                rowCapacity = capacity
                invalidate()
            }
        }
    }

    override fun onGetTemplate(): Template = carListTemplate(carContext, ::buildTemplate)

    /** Template body; guarded by [carListTemplate] (spec: car-host-fault-isolation). */
    private fun buildTemplate() = MapTemplateFactory.buildMenuContent(
        carContext = carContext,
        page = MapMenuMapper.page(
            entries = MapMenuMapper.menuEntries(mapUnavailable = mapUnavailable),
            capacity = rowCapacity,
            page = page
        ),
        onEntry = { entry ->
            menuEntryAction(
                entry = entry,
                carContext = carContext,
                scope = scope,
                navigationViewModel = navigationViewModel,
                resolvedDark = resolvedDark
            ).invoke()
        },
        onNextPage = {
            // A page row on the last page carries nothing; a further page continues the same
            // sequence (design D4).
            armScreenPush(carContext, scope, "MenuPageScreen") {
                MenuPageScreen(
                    carContext = carContext,
                    navigationViewModel = navigationViewModel,
                    page = page + 1,
                    resolvedDark = resolvedDark,
                    mapUnavailable = mapUnavailable,
                    backgroundDispatcher = backgroundDispatcher
                )
            }
        }
    )
}