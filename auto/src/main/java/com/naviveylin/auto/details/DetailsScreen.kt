package com.naviveylin.auto.details

import android.graphics.Rect
import android.util.Log
import android.view.Surface
import android.view.View
import androidx.car.app.CarContext
import androidx.car.app.Screen
import androidx.car.app.ScreenManager
import androidx.car.app.model.Action
import androidx.car.app.model.Header
import androidx.car.app.model.ItemList
import androidx.car.app.model.ListTemplate
import androidx.car.app.model.Row
import androidx.car.app.model.Template
import androidx.car.app.navigation.model.MapController
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleOwner
import com.framstag.libosmscout.client.FavoriteLocation
import com.framstag.libosmscout.client.ObjectDescription
import com.naviveylin.auto.R
import com.naviveylin.core.platform.AutoEntryPoint
import com.naviveylin.core.port.AutoPosition
import com.naviveylin.core.platform.CarSurfaceOwner
import com.naviveylin.core.port.NavigationViewModel
import com.naviveylin.core.geometry.ProjectionUtils
import com.naviveylin.core.guidance.SurfaceOrigin
import com.naviveylin.core.details.DetailsInput
import com.naviveylin.core.details.DetailsResolver
import com.naviveylin.core.guidance.formatCoordinatePair
import dagger.hilt.android.EntryPointAccessors
import kotlin.math.asin
import kotlin.math.cos
import kotlin.math.log2
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import com.naviveylin.auto.host.carScreenScope
import com.naviveylin.auto.host.CarScreenObservations
import com.naviveylin.auto.host.enableBackNavigation
import com.naviveylin.auto.host.guardedHostCall
import com.naviveylin.auto.host.postTemplateRefresh
import com.naviveylin.auto.host.carScreenTemplate
import com.naviveylin.auto.host.armShowOnMapSwap
import com.naviveylin.auto.render.RendererGate
import com.naviveylin.auto.render.AutoMapRenderer
import com.naviveylin.auto.render.RendererState
import com.naviveylin.auto.render.publishCarViewportCenter
import com.naviveylin.auto.map.MapScreen
import com.naviveylin.auto.map.MapTemplateFactory
import com.naviveylin.auto.map.paneOffsetCenter

/**
 * Destination details screen for Android Auto (spec: auto-destination-details).
 *
 * Shows a map preview of the destination (libosmscout-rendered via
 * [AutoMapRenderer], destination marker at the position) with a pane overlaid
 * containing the reverse-geocoded address, coordinates, and object
 * description as labeled rows. "Navigate to" starts navigation;
 * "Show" closes the details and centers the browse map on the destination.
 * Shared by all entry points: map tap, search results, and POI results.
 *
 * When [preloadedDescription] is provided (single-candidate map tap), the
 * object description is not re-queried.
 */
class DetailsScreen(
    carContext: CarContext,
    private val navigationViewModel: NavigationViewModel,
    private val lat: Double,
    private val lon: Double,
    private val preloadedDescription: ObjectDescription? = null,
    private val mag: Int = DEFAULT_MAGNIFICATION,
    private val nameHint: String? = null,
    /**
     * Dispatcher of the hop that touches the native client (spec: auto-map-renderer — A screen
     * observation resolves its provider off the host thread; design D1). Defaults to
     * [Dispatchers.Default], the production value; injectable so a case can own the hop it asserts.
     */
    private val backgroundDispatcher: CoroutineDispatcher = Dispatchers.Default
) : Screen(carContext) {

    private var address: Array<String>? = null
    private var description: ObjectDescription? = null
    private var gpsPosition: AutoPosition? = null
    private var favorites: Map<String, List<FavoriteLocation>> = emptyMap()
    private val loadScope = carScreenScope("DetailsScreen")

    private val entryPoint = EntryPointAccessors.fromApplication(
        carContext.applicationContext,
        AutoEntryPoint::class.java
    )
    private val locationProvider = entryPoint.autoLocationProvider()
    private val favoritesProvider = entryPoint.autoFavoritesProvider()

    /**
     * Shared-state observations for this screen (spec: auto/screen-observation; design
     * D2): [CarScreenObservations] owns how long each observation lives,
     * [DetailsScreenObservations] owns what is observed. Started in `onStart`, stopped in
     * `onStop`, so a background round trip or a push/pop cycle can never leave an
     * observation applying favorites, fix or basemap work while the screen is not visible.
     *
     * Declared before the `init` block on purpose: everything the observations touch is
     * initialized here, never by an `init` body that runs during construction (TODO.md §80).
     */
    private val observations = CarScreenObservations()
    private val screenObservations = DetailsScreenObservations(
        observations = observations,
        locationProvider = locationProvider,
        favoritesProvider = favoritesProvider,
        backgroundDispatcher = backgroundDispatcher,
        basemapNotifier = entryPoint.basemapReloadNotifier(),
        onFix = ::onGpsFix,
        onFavorites = ::onFavorites,
        onBasemapRevision = ::onBasemapRevision
    )

    /**
     * Session-scoped car surface owner (spec: car-host-fault-isolation — Single-owner
     * car surface): the session's host forwards the car surface and gesture events to
     * this screen while it is attached, and the host — not the screen — releases the
     * surface.
     */
    private val surfaceHost = entryPoint.autoSurfaceHost()

    /**
     * Renderer-bound state buffers here until the renderer is ready (spec:
     * auto-map-renderer — "Renderer initialization off the car-app main thread"):
     * the native client first-touch and the renderer construction run in
     * [rendererInitJob] on a background dispatcher, so neither this constructor nor a
     * host callback builds the native client on the car-app main thread.
     */
    /**
     * Renderer-bound state and the map's availability state (spec: car-host-fault-isolation — A
     * repeatedly faulting car renderer recovers, then degrades visibly). Internal so tests can
     * drive the availability state and assert what the screen carries.
     */
    internal val rendererGate = RendererGate()
    private var rendererInitJob: Job? = null

    private var surfaceWidth = 0
    private var surfaceHeight = 0
    private var surfaceDpi = DEFAULT_DPI

    /** Surface-refresh (invalidate) attempts left for this screen start. */
    private var surfaceRefreshAttempts = 0

    /**
     * True once the map could not be drawn any more (spec: car-host-fault-isolation — A
     * repeatedly faulting car renderer recovers, then degrades visibly; design D5). Carried as a
     * disabled first row, so the host draws it even when the surface cannot.
     */
    private var mapDegraded = false

    init {
        enableBackNavigation()
        // Async renderer init (design D2): first-touch the native client singleton off
        // the main thread and build the renderer, then publish it into the gate. The
        // constructor stays on the main thread only for cheap bookkeeping.
        rendererInitJob = loadScope.launch {
            val client = withContext(Dispatchers.Default) {
                val client = entryPoint.autoClientProvider().client()
                client
            }
            // Constructed and published on the main thread with no suspension in
            // between, so a cancellation during the background work can never drop an
            // already-constructed renderer (spec: auto-map-renderer — "Renderer
            // constructed while the screen is being destroyed").
            //
            // The renderer starts with the car display's density and adopts the delivered
            // surface DPI — all overlay math and every render request use that one value
            // (same as MapScreen; spec: `render-projection-dpi`).
            rendererGate.rendererFactory = { supervisor ->
                AutoMapRenderer(
                    client,
                    carContext.resources.displayMetrics.densityDpi.toDouble(),
                    lat,
                    lon,
                    mag,
                    loops = supervisor
                )
            }
            rendererGate.reattachSurface = {
                guardedHostCall("attach surface (renderer re-created)") { surfaceHost.attach(surfaceOwner) }
            }
            rendererGate.publish(
                AutoMapRenderer(
                    client,
                    carContext.resources.displayMetrics.densityDpi.toDouble(),
                    lat,
                    lon,
                    mag,
                    loops = rendererGate.renderSupervisor
                )
            )
        }

        // Reverse-geocode + describe the selected location off the main
        // thread; invalidate when the JNI results arrive. When the caller
        // already resolved the object (single candidate), the description is
        // passed in and not re-queried.
        loadScope.launch {
            val result = withContext(Dispatchers.Default) {
                // The native client is resolved here, on the background dispatcher —
                // never in the constructor (spec: auto-map-renderer — Renderer
                // initialization off the car-app main thread).
                val client = entryPoint.autoClientProvider().client()
                var addr: Array<String>? = null
                var desc: ObjectDescription? = preloadedDescription
                try {
                    addr = client.getAddressAt(lat, lon)
                } catch (e: Exception) {
                    Log.w(TAG, "getAddressAt failed", e)
                }
                if (desc == null) {
                    try {
                        desc = client.getDescription(lat, lon, mag)
                    } catch (e: Exception) {
                        Log.w(TAG, "getDescription failed", e)
                    }
                }
                addr to desc
            }
            address = result.first
            description = result.second
            // Refresh the destination marker label once the name is known.
            rendererGate.setDestinationMarker(lat, lon, destinationName())
            invalidate()
        }

        // Favorites, the GPS position feed and basemap data revisions are NOT collected here:
        // they are this screen's shared-state observations and live on the started period
        // (`screenObservations`, started in onStart / stopped in onStop), so a stopped screen
        // never sends a marker, a viewport or a template invalidation (spec:
        // auto/screen-observation — A stopped screen performs no renderer or host work; design
        // D2/D3). Only the screen's own constructor-time work stays on this scope.

        // If the host delivered a surface we cannot lock, drop it and ask the host for
        // a fresh one. Throttled inside the renderer and capped per screen start (same
        // as MapScreen). Wired once the renderer exists: resolving it here must not
        // build the native client on the main thread.
        loadScope.launch {
            rendererGate.renderer.collect { renderer ->
                if (renderer == null) return@collect
                renderer.onSurfaceFailed = {
                    // Reported from the render thread; the car-app library wants the refresh
                    // on the main thread (spec: car-host-fault-isolation — Template
                    // invalidation is main-thread only).
                    postTemplateRefresh {
                        if (lifecycle.currentState.isAtLeast(Lifecycle.State.STARTED) &&
                            surfaceRefreshAttempts < MAX_SURFACE_REFRESH_ATTEMPTS
                        ) {
                            surfaceRefreshAttempts++
                            Log.w(TAG, "surface failed — invalidating to request a fresh surface (attempt $surfaceRefreshAttempts)")
                            invalidate()
                        }
                    }
                }
                // Loop-fault recovery (spec: car-host-fault-isolation — A repeatedly faulting
                // car renderer recovers, then degrades visibly; design D3/D4): the renderer
                // reports from its own dispatcher, the gate is a main-thread object.
                renderer.onRendererRecoveryRequested = {
                    postTemplateRefresh { rendererGate.onRendererRecoveryRequested() }
                }
                renderer.onRendererDegraded = {
                    postTemplateRefresh { rendererGate.markDegraded() }
                }
            }
        }

        // Map availability (design D5): the gate owns the state, the screen mirrors it into the
        // content list. Main thread only.
        loadScope.launch {
            rendererGate.rendererState.collect { state ->
                val degraded = state == RendererState.DEGRADED
                if (degraded != mapDegraded) {
                    mapDegraded = degraded
                    Log.w(TAG, "map state -> $state")
                    postTemplateRefresh { invalidate() }
                }
            }
        }

        lifecycle.addObserver(object : DefaultLifecycleObserver {
            override fun onStart(owner: LifecycleOwner) {
                surfaceRefreshAttempts = 0
                // A fresh started period re-arms the fault counters and the re-creation budget
                // (design D7).
                rendererGate.startPeriod()
                surfaceHost.attach(surfaceOwner)
                rendererGate.resume()
                screenObservations.start()
            }
            override fun onStop(owner: LifecycleOwner) {
                // The last frame this map drew is the car surface's search distance reference once the
                // screen stops drawing (spec: search-result-ranking — distance reference).
                publishCarViewportCenter(
                    rendererGate.renderer.value,
                    entryPoint.carMapViewportProvider()
                )
                // Every observation ends with the started period (spec: auto/screen-observation
                // — One instance of each observation per started period).
                observations.stop()
                rendererGate.pause()
                // Stop drawing on the session's surface (spec: auto-map-renderer — A
                // stopped renderer holds no surface or frame buffer): detach the surface
                // reference and drop the overrun frame buffer, so this renderer cannot lock
                // the one session surface while another screen draws through it. Detach
                // only: the session owns the surface's lifetime, so a screen that stops
                // underneath a pushed screen neither clears the new screen's surface nor
                // releases the queue it draws through (spec: car-host-fault-isolation —
                // Single-owner car surface).
                rendererGate.detachSurface()
                surfaceHost.detach(surfaceOwner)
            }
            override fun onDestroy(owner: LifecycleOwner) {
                surfaceHost.detach(surfaceOwner)
                // Cancel a still-running init first, so no renderer work continues after
                // the screen is destroyed (spec: auto-map-renderer — "Renderer still
                // initializing when the screen stops").
                rendererInitJob?.cancel()
                rendererGate.destroy()
                // A destroy without a stop must not leave an observation running.
                observations.stop()
                loadScope.cancel()
            }
        })
    }

    override fun onGetTemplate(): Template = carScreenTemplate(carContext, ::buildTemplate)

    /** Template body; guarded by [carScreenTemplate] (spec: car-host-fault-isolation). */
    private fun buildTemplate(): Template {
        val onNavigate: () -> Unit = {
                Log.d(TAG, "Navigate to: destination='${destinationName() ?: "-"}'")
            navigationViewModel.navigateTo(
                lat,
                lon,
                destinationName(),
                SurfaceOrigin.CAR
            )
        }

        val onShow: () -> Unit = {
            Log.d(TAG, "Show on map: destination='${destinationName() ?: "-"}'")
            // The host's click callback returns before any screen is built and before the
            // stack is mutated (spec: car-host-fault-isolation — Host callbacks answer
            // promptly, "Template row action opens a screen"; design D6): building the
            // target screen resolves the Hilt entry point, first-touches its providers and
            // starts its renderer, none of which belongs on the host's answering path.
            armShowOnMapSwap(
                carContext = carContext,
                scope = loadScope,
                what = "show on map"
            ) {
                MapScreen(
                    carContext, navigationViewModel,
                    initialCenter = lat to lon,
                    initialZoom = mag,
                    initialDestinationName = destinationName()
                )
            }
        }

        // "Navigate to" + "Show" as clickable rows at the top of the list:
        // ListTemplate actions are FAB-icon-only (car-app constraint) — a
        // titled action throws "exceeded max number of 0 actions with custom
        // titles", so the actions ride on rows (same as the map menu).
        val listBuilder = ItemList.Builder()
        if (mapDegraded) {
            // Not clickable: a state statement, not an action (spec: car-host-fault-isolation —
            // A repeatedly faulting car renderer recovers, then degrades visibly).
            listBuilder.addItem(
                Row.Builder()
                    .setTitle(carContext.getString(R.string.map_unavailable))
                    .setEnabled(false)
                    .build()
            )
        }
        listBuilder.addItem(buildNavigateRow(carContext, onNavigate))
        listBuilder.addItem(buildShowRow(carContext, onShow))
        // Favorite management (spec: auto-destination-details — favorite
        // management on details screen): save/remove reflects the store state.
        if (isFavorite()) {
            listBuilder.addItem(
                buildRemoveFavoriteRow(carContext) {
                    loadScope.launch { favoritesProvider.removeFavorite(lat, lon) }
                }
            )
        } else {
            listBuilder.addItem(
                buildSaveFavoriteRow(carContext) {
                    loadScope.launch {
                        favoritesProvider.addFavorite(
                            resolveTitle(
                                address,
                                description,
                                carContext.getString(R.string.location_title_generic),
                                nameHint
                            ),
                            lat,
                            lon
                        )
                    }
                }
            )
        }
        buildAttributeList(
            carContext = carContext,
            lat = lat,
            lon = lon,
            address = address,
            description = description,
            nameHint = nameHint
        ).forEach { listBuilder.addItem(it) }

        // All attributes as a scrollable/paged list over the map preview
        // (spec: auto-destination-details — all description attributes shown;
        // the host pages when the list exceeds one page).
        val contentTemplate = ListTemplate.Builder()
            .setHeader(
                Header.Builder()
                    .setTitle(
                        resolveTitle(
                            address,
                            description,
                            carContext.getString(R.string.location_title_generic),
                            nameHint
                        )
                    )
                    .setStartHeaderAction(Action.BACK)
                    .build()
            )
            .setSingleList(listBuilder.build())
            .build()

        // Map preview with the attribute list overlaid (same pattern as the
        // map menu: MapWithContentTemplate + ListTemplate content).
        return MapTemplateFactory.buildTemplate(
            mapController = MapController.Builder().build(),
            contentTemplate = contentTemplate
        )
    }

    /**
     * Best-known destination name for the navigation context and the map
     * marker: the resolved street address, else the region, else the caller's
     * name hint (search label), else null (coordinates fallback).
     */
    private fun destinationName(): String? = resolveDestinationName(address, nameHint)

    /** True when the destination is already saved as a favorite (any group). */
    private fun isFavorite(): Boolean =
        favorites.values.flatten().any { it.lat == lat && it.lon == lon }

    /**
     * Car-surface owner for this screen (spec: car-host-fault-isolation — Single-owner
     * car surface; design D1). Registered with the session's [surfaceHost] on start and
     * detached on stop; adoption of a retained surface happens in [attach].
     */
    private val surfaceOwner: CarSurfaceOwner = object : CarSurfaceOwner {
        override fun onCarSurfaceAvailable(surface: Surface, width: Int, height: Int, dpi: Double) {
            surfaceWidth = width
            surfaceHeight = height
            surfaceDpi = dpi.takeIf { it > 0.0 } ?: DEFAULT_DPI
            Log.d(TAG, "Details surface available: ${surfaceWidth}x${surfaceHeight} @ ${surfaceDpi}dpi")
            // The delivered DPI reaches the renderer through the gate — a host callback
            // must not resolve the client (spec: car-host-fault-isolation — Host callbacks
            // answer promptly), and every render request carries the value.
            rendererGate.setDestinationMarker(lat, lon, destinationName())
            rendererGate.onSurfaceAvailable(surface, surfaceWidth, surfaceHeight, surfaceDpi)
            // Center the destination in the visible map area (the part
            // not covered by the host's pane panel) once the surface
            // dimensions are known.
            applyViewport()
        }

        override fun onCarSurfaceDestroyed() {
            Log.d(TAG, "Details surface destroyed")
            surfaceWidth = 0
            surfaceHeight = 0
            surfaceDpi = DEFAULT_DPI
            rendererGate.onSurfaceDestroyed()
        }

        // Static preview: host areas are not tracked — the preview centers through paneOffsetCenter (applyViewport).
        override fun onCarVisibleAreaChanged(visible: Rect) = Unit
        override fun onCarStableAreaChanged(stable: Rect) = Unit

        // Static preview: no gesture handling (design decision 2).
        override fun onCarScroll(distanceX: Float, distanceY: Float) = Unit
        override fun onCarScale(focusX: Float, focusY: Float, scaleFactor: Float) = Unit
        override fun onCarClick(x: Float, y: Float) = Unit
        override fun onCarFling(velocityX: Float, velocityY: Float) = Unit
    }

    /**
     * One emitted GPS fix of the started period (spec: auto/screen-observation; design D2):
     * draw the GPS marker on the preview and, when both the destination and a fix are known,
     * zoom so both are visible (parity with the phone mini map, spec: auto-destination-details
     * — map preview). A stopped screen never reaches this method.
     */
    private fun onGpsFix(pos: AutoPosition) {
        gpsPosition = pos
        rendererGate.setGpsMarker(pos.lat, pos.lon, pos.bearing, pos.accuracy)
        applyViewport()
    }

    /**
     * One emitted favorites state of the started period (spec: auto/screen-observation; design
     * D2): keep it for the add/remove favorite action row and put the markers on the preview
     * (parity with the browse map, spec: auto-destination-details — favorite management on
     * details screen).
     */
    private fun onFavorites(favorites: Map<String, List<FavoriteLocation>>) {
        this.favorites = favorites
        rendererGate.setFavoriteLocations(favorites.values.flatten())
        invalidate()
    }

    /**
     * One emitted basemap revision of the started period (spec: auto/screen-observation; design
     * D2): re-render the preview without an app restart (spec: basemap-loading).
     */
    private fun onBasemapRevision() {
        rendererGate.invalidateData()
    }

    /**
     * Center the viewport so the destination (or the destination-to-fix
     * midpoint when a GPS fix is known) sits in the center of the visible map
     * area — the part not covered by the host's pane panel. Without a fix the
     * preview stays at [mag]; with a fix it zooms so both points are visible.
     */
    private fun applyViewport() {
        if (surfaceWidth <= 0 || surfaceHeight <= 0) return
        val pos = gpsPosition
        val rtl = carContext.resources.configuration.layoutDirection == View.LAYOUT_DIRECTION_RTL
        if (pos != null) {
            val zoom = fitZoom(lat, lon, pos.lat, pos.lon)
            val midLat = (lat + pos.lat) / 2.0
            val midLon = (lon + pos.lon) / 2.0
            val (clat, clon) = paneOffsetCenter(midLat, midLon, zoom.toDouble(), surfaceWidth, surfaceHeight, surfaceDpi, rtl)
            rendererGate.setViewport(clat, clon, zoom, 0.0)
        } else {
            val (clat, clon) = paneOffsetCenter(lat, lon, mag.toDouble(), surfaceWidth, surfaceHeight, surfaceDpi, rtl)
            rendererGate.setViewport(clat, clon, mag, 0.0)
        }
    }

    /**
     * Largest whole zoom level whose ground span (smaller viewport dimension,
     * Mercator at the destination latitude) covers the destination-to-fix
     * distance with padding. Clamped to the renderer's zoom range.
     */
    private fun fitZoom(destLat: Double, destLon: Double, posLat: Double, posLon: Double): Int {
        val dLat = Math.toRadians(posLat - destLat)
        val dLon = Math.toRadians(posLon - destLon)
        val a = sin(dLat / 2.0).pow(2) +
            cos(Math.toRadians(destLat)) * cos(Math.toRadians(posLat)) * sin(dLon / 2.0).pow(2)
        val distance = 2.0 * ProjectionUtils.EARTH_RADIUS * asin(sqrt(a))
        if (distance <= 0.0) return mag
        val minDim = min(surfaceWidth, surfaceHeight).coerceAtLeast(1)
        val extentMeter = 2.0 * Math.PI * ProjectionUtils.EARTH_RADIUS
        // Ground span at zoom z for minDim pixels:
        //   span = minDim * (extentMeter / 2^z / 256) * (REFERENCE_DPI / dpi)
        // Require span >= distance * margin (both points + padding).
        val margin = 1.6
        val z = log2(
            extentMeter * minDim * ProjectionUtils.REFERENCE_DPI /
                (256.0 * surfaceDpi * distance * margin)
        )
        return z.toInt().coerceIn(AutoMapRenderer.MIN_ZOOM, AutoMapRenderer.MAX_ZOOM)
    }

    companion object {
        private const val TAG = "DetailsScreen"

        /** Magnification for object description queries when no map viewport is available. */
        const val DEFAULT_MAGNIFICATION = 15

        private const val DEFAULT_DPI = 160.0

        /** Max invalidate() calls to recover a dead surface per screen start. */
        private const val MAX_SURFACE_REFRESH_ATTEMPTS = 2
    }
}

/**
 * Builds the "Navigate to" row (spec: auto-destination-details) — the
 * first list row that starts navigation, marked with a unicode direction
 * glyph so it reads as an action. Label aligned with the phone details
 * dialog. Extracted for testability: tapping the row fires [onNavigate].
 * Rendered as a row because ListTemplate actions are FAB-icon-only (no
 * custom titles).
 */
internal fun buildNavigateRow(carContext: CarContext, onNavigate: () -> Unit): Row =
    Row.Builder()
        .setTitle(carContext.getString(R.string.navigate_to))
        .setOnClickListener { onNavigate() }
        .build()

/**
 * Builds the "Show" row (spec: auto-destination-details) — the second list
 * item that closes the details and shows the destination on the browse map,
 * marked with a unicode target glyph so it reads as an action. Extracted
 * for testability: tapping the row fires [onShow].
 */
internal fun buildShowRow(carContext: CarContext, onShow: () -> Unit): Row =
    Row.Builder()
        .setTitle(carContext.getString(R.string.show))
        .setOnClickListener { onShow() }
        .build()

/**
 * Builds the "Add to Favorites" row (spec: auto-destination-details —
 * favorite management on details screen), marked with a star glyph. Label
 * aligned with the phone details dialog (spec: cross-variant-ui-parity).
 * Extracted for testability: tapping the row fires [onSave].
 */
internal fun buildSaveFavoriteRow(carContext: CarContext, onSave: () -> Unit): Row =
    Row.Builder()
        .setTitle(carContext.getString(R.string.add_to_favorites))
        .setOnClickListener { onSave() }
        .build()

/**
 * Builds the "Remove from Favorites" row (spec: auto-destination-details —
 * favorite management on details screen), marked with an empty-star glyph.
 * Label aligned with the phone details dialog (spec: cross-variant-ui-parity).
 * Extracted for testability: tapping the row fires [onRemove].
 */
internal fun buildRemoveFavoriteRow(carContext: CarContext, onRemove: () -> Unit): Row =
    Row.Builder()
        .setTitle(carContext.getString(R.string.remove_from_favorites))
        .setOnClickListener { onRemove() }
        .build()

/**
 * Builds the details attribute list (spec: auto-destination-details).
 *
 * Pure and testable: every row carries a label (title) with its value (text),
 * in order — "Coordinates" (always), "Address" (resolved street + house
 * number + postal code + city), "Area" (admin hierarchy → reverse region →
 * description IsIn → postal area), then ALL object description entries
 * (label/value) in native order — no row cap; the host pages when the list
 * exceeds one page, so every attribute returned by the description API
 * (opening hours, phone, …) is reachable. Resolution and entry filtering are
 * shared with the phone details dialog via [DetailsResolver] (phone is the
 * lead view).
 */
internal fun buildAttributeList(
    carContext: CarContext,
    lat: Double,
    lon: Double,
    address: Array<String>?,
    description: ObjectDescription?,
    nameHint: String? = null
): List<Row> {
    val rows = mutableListOf<Row>()

    // Coordinates — always present, locale-stable (spec:
    // auto-destination-details — Coordinate row uses the locale-stable format;
    // i18n-l10n — Coordinate string is locale-stable): the pair matches the
    // navigation template's destination text instead of following the device
    // locale (a German device used to read "51,51391, 7,47434").
    rows.add(
        Row.Builder()
            .setTitle(carContext.getString(R.string.coordinates))
            .addText(formatCoordinatePair(lat, lon))
            .build()
    )

    // One shared resolution pass (spec: align-details-actions-and-shared-data
    // — DetailsData bundle): address, area, and the filtered display entries.
    // The caller's label doubles as the object name (POI/search results carry
    // the name in the label, phone parity) so the header shows the name even
    // when the description lacks a General/Name entry.
    val input = DetailsInput(
        label = nameHint,
        name = nameHint,
        adminRegionHierarchy = null,
        postalArea = null,
        description = description,
        resolvedAddress = address
    )
    val data = DetailsResolver.resolve(input, carContext.getString(R.string.location_title_generic), nameHint)
    val addressLine = data.address
    if (addressLine != null) {
        rows.add(Row.Builder().setTitle(carContext.getString(R.string.address)).addText(addressLine).build())
    }
    val area = data.area
    if (area != null) {
        rows.add(Row.Builder().setTitle(carContext.getString(R.string.area)).addText(area).build())
    }

    // ALL object description entries (label → value), in native order, after
    // the shared filter (blank skip + street/address dedup).
    for (entry in data.displayEntries) {
        rows.add(
            Row.Builder()
                .setTitle(entry.labelKey)
                .addText(entry.value?.trim().orEmpty())
                .build()
        )
    }

    return rows
}

/**
 * Resolves the details screen title (spec: auto-destination-details — title
 * scenarios): the object description's `General/Name` entry, else the resolved
 * full address (street + house number + postal code + city), else the caller's
 * name/label hint, else [genericTitle] — the car's localized generic location
 * title (spec: `i18n-l10n` — the shared resolver owns no display word). Pure
 * and testable; delegates to the shared [DetailsResolver] (phone is lead view).
 */
internal fun resolveTitle(
    address: Array<String>?,
    description: ObjectDescription?,
    genericTitle: String,
    nameHint: String? = null
): String {
    val input = DetailsInput(
        label = nameHint,
        name = nameHint,
        adminRegionHierarchy = null,
        postalArea = null,
        description = description,
        resolvedAddress = address
    )
    return DetailsResolver.resolveTitle(input, genericTitle, nameHint = nameHint)
}

/**
 * Best-known destination name for the navigation context and the map marker:
 * the resolved full address, else the region, else the caller's name hint,
 * else null (coordinates fallback). Pure and testable; delegates to the
 * shared [DetailsResolver].
 */
internal fun resolveDestinationName(
    address: Array<String>?,
    nameHint: String? = null
): String? {
    val input = DetailsInput(
        label = nameHint,
        name = nameHint,
        adminRegionHierarchy = null,
        postalArea = null,
        description = null,
        resolvedAddress = address
    )
    return DetailsResolver.resolveDestinationName(input, nameHint)
}
