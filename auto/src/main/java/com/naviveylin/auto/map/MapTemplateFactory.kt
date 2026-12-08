package com.naviveylin.auto.map

import androidx.car.app.CarContext
import com.naviveylin.auto.R
import androidx.car.app.model.Action
import androidx.car.app.model.ActionStrip
import androidx.car.app.model.Header
import androidx.car.app.model.ItemList
import androidx.car.app.model.ListTemplate
import androidx.car.app.model.Row
import androidx.car.app.navigation.model.MapController
import androidx.car.app.navigation.model.MapWithContentTemplate
import androidx.car.app.navigation.model.NavigationTemplate
import androidx.car.app.navigation.model.PanModeListener
import com.naviveylin.auto.favourites.FavoritesScreenMapper

/**
 * Pure factory for the browsing-map template (extracted for testability).
 *
 * The host API requires a content template on [MapWithContentTemplate]; the
 * content doubles as the search control: a single clickable "Search" row
 * (ListTemplate content — PaneTemplate rows cannot take click listeners,
 * `ROW_CONSTRAINTS_PANE`). The map action strip (left edge) rides on the
 * [MapController] per the car-app 1.7.0 migration guidance.
 */
object MapTemplateFactory {

    /**
     * Menu content in the host content slot, with app header: one page of the menu's ordered entry
     * sequence, at most the host's capacity of rows (spec: auto-map-layout — Content box acts as the
     * app menu; spec: car-list-row-limit — A car list never presents more rows than the host
     * displays; design D1/D4/D5, issue #1112).
     *
     * [page] is [MapMenuMapper.page]'s answer: the rows this page shows and how many entries remain
     * after them. The page row for the remainder is added here from [onNextPage] — the caller pushes
     * the next page of the same sequence, so the pages partition the menu and every entry stays
     * reachable while driving. The degraded notice is one of the page's entries and carries no click
     * ([MapMenuMapper.MenuEntry.enabled] false): the map surface cannot carry that message reliably
     * once its frame path fails, so the host-drawn list does (spec: car-host-fault-isolation — A
     * repeatedly faulting car renderer recovers, then degrades visibly).
     *
     * [title] names the page's header: the root menu uses the app name, a page opened from a page row
     * the same, because both present the one menu.
     */
    fun buildMenuContent(
        carContext: CarContext,
        page: FavoritesScreenMapper.Page<MapMenuMapper.MenuEntry>,
        onEntry: (MapMenuMapper.MenuEntry) -> Unit,
        onNextPage: () -> Unit,
        title: String = carContext.getString(R.string.app_name)
    ): ListTemplate = ListTemplate.Builder()
        .setHeader(
            Header.Builder()
                .setTitle(title)
                .setStartHeaderAction(Action.APP_ICON)
                .build()
        )
        .setSingleList(
            ItemList.Builder()
                .apply {
                    for (entry in page.rows) {
                        addItem(entryRow(carContext, entry, onEntry))
                    }
                    if (page.hasFurtherPage) {
                        addItem(
                            Row.Builder()
                                .setTitle(carContext.getString(R.string.more_items, page.remaining))
                                .setOnClickListener(onNextPage)
                                .build()
                        )
                    }
                }
                .build()
        )
        .build()

    /** One menu row: its declared wording, and the tap only where the entry is an action. */
    private fun entryRow(
        carContext: CarContext,
        entry: MapMenuMapper.MenuEntry,
        onEntry: (MapMenuMapper.MenuEntry) -> Unit
    ): Row = Row.Builder()
        .setTitle(carContext.getString(entry.titleRes))
        .setEnabled(entry.enabled)
        .apply { if (entry.enabled) setOnClickListener { onEntry(entry) } }
        .build()

    /**
     * Assemble the map template with the given [mapController] (which carries
     * the left map action strip), the [contentTemplate] and optional right
     * [actionStrip].
     */
    fun buildTemplate(
        mapController: MapController,
        contentTemplate: androidx.car.app.model.Template,
        actionStrip: ActionStrip? = null
    ): MapWithContentTemplate {
        val builder = MapWithContentTemplate.Builder()
            .setMapController(mapController)
            .setContentTemplate(contentTemplate)
        actionStrip?.let { builder.setActionStrip(it) }
        return builder.build()
    }

    /**
     * Assemble a full-screen [NavigationTemplate] with the given [mapActionStrip]
     * (left map edge) and [actionStrip] (right edge).
     *
     * NavigationTemplate is the only template with NO content slot — the map
     * fills the surface, so no host-rendered panel/box ("Free driving" box on
     * MapWithContentTemplate, "No items" on MapTemplate) overlays it. The
     * earlier belief that the AAOS emulator's host locks the navigation
     * surface predates the renderer fixes (missing finally-unlock leaked the
     * lock — every later lockCanvas threw "already locked"); with the
     * finally/release/isValid fixes in place the surface renders like any
     * other. Free driving passes no NavigationInfo — the template renders the
     * bare map; the host shows its own compass (cosmetic overlap with the
     * app's rose, accepted).
     */
    fun buildFullScreenTemplate(
        mapActionStrip: ActionStrip,
        actionStrip: ActionStrip,
        panModeListener: PanModeListener? = null
    ): NavigationTemplate {
        val builder = NavigationTemplate.Builder()
            .setMapActionStrip(mapActionStrip)
            .setActionStrip(actionStrip)
        // Host pan affordance (spec: auto/map-pan) — see buildNavigationTemplate.
        panModeListener?.let { builder.setPanModeListener(it) }
        return builder.build()
    }

    /**
     * Assemble a full-screen map template whose only host-drawn row states that the map is
     * unavailable — the template a started screen answers while no frame has landed.
     *
     * [buildFullScreenTemplate]'s `NavigationTemplate` has no content slot, so its notice can only be
     * painted on the surface — and a surface with no frame has nothing to keep it on
     * ([MapUnavailableOverlay]'s own KDoc). The failure path therefore takes the template that has a
     * slot and spends it on that single disabled row, the shape [buildMenuContent]'s `mapUnavailable`
     * row already uses; the healthy path keeps the content-slotless template. A [MapController] is
     * still set, strip or no strip, so the host keeps delivering the surface the screen draws on once
     * a frame lands and the screen can go back to [buildFullScreenTemplate] (spec: auto/free-driving —
     * A full-screen car map with no frame states that the map is unavailable).
     */
    fun buildMapUnavailableTemplate(
        carContext: CarContext,
        mapActionStrip: ActionStrip?,
        actionStrip: ActionStrip?,
        panModeListener: PanModeListener? = null
    ): MapWithContentTemplate {
        val content = ListTemplate.Builder()
            .setSingleList(
                ItemList.Builder()
                    .addItem(
                        Row.Builder()
                            .setTitle(carContext.getString(R.string.map_unavailable))
                            .setEnabled(false)
                            .build()
                    )
                    .build()
            )
            .build()
        val mapController = MapController.Builder()
            .apply {
                mapActionStrip?.let { setMapActionStrip(it) }
                panModeListener?.let { setPanModeListener(it) }
            }
            .build()
        val builder = MapWithContentTemplate.Builder()
            .setMapController(mapController)
            .setContentTemplate(content)
        actionStrip?.let { builder.setActionStrip(it) }
        return builder.build()
    }
}
