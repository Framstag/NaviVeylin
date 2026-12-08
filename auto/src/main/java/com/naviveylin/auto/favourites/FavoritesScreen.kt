package com.naviveylin.auto.favourites

import android.util.Log
import androidx.car.app.CarContext
import androidx.car.app.Screen
import androidx.car.app.model.Action
import androidx.car.app.model.Header
import androidx.car.app.model.ItemList
import androidx.car.app.model.ListTemplate
import androidx.car.app.model.Row
import com.framstag.libosmscout.client.FavoriteLocation
import com.framstag.libosmscout.client.StarredFavoriteLocation
import com.naviveylin.auto.R
import com.naviveylin.core.platform.AutoEntryPoint
import com.naviveylin.core.diagnostics.DiagnosticsLog
import com.naviveylin.core.port.NavigationViewModel
import com.naviveylin.core.guidance.SurfaceOrigin
import com.naviveylin.core.runtime.orderedGroupNames
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import dagger.hilt.android.EntryPointAccessors
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import com.naviveylin.auto.host.carScreenScope
import com.naviveylin.auto.host.CarScreenObservations
import com.naviveylin.auto.host.CarListCapacityReader
import com.naviveylin.auto.host.enableBackNavigation
import com.naviveylin.auto.host.CAR_SCREEN_DIAG_TAG
import com.naviveylin.auto.host.carListTemplate
import com.naviveylin.auto.host.armScreenPush

/**
 * Android Auto screen for browsing favorite locations using [ListTemplate]. Backed by
 * [AutoFavoritesProvider] via [AutoEntryPoint].
 *
 * Three modes, all of them read-only browsers whose rows start the destination-picker flow:
 *
 * - **The all-favorites level** (`starredOnly = false`, `groupName = null`): one row per non-empty
 *   group, in the stored group order, showing the group name and its favorite count. A group row
 *   opens that group's level (spec: auto-favorites — The all-favorites mode lists groups first).
 * - **A group's level** (`groupName` set): that group's favorites in the stored favorite order.
 * - **The starred level** (`starredOnly = true`): the stored starred order, one list spanning all
 *   groups, so it has no group rows (spec `auto-favorites`; spec `starred-ordering`).
 *
 * Every level presents at most the row capacity the connected host displays and keeps the remainder
 * reachable through its final page row (spec: `car-list-row-limit`; design D4) — the host silently
 * ignores rows over that capacity, which is how the flat sectioned list this replaces used to lose
 * groups and favorites without a signal.
 *
 * Uses [ListTemplate] (not [PlaceListNavigationTemplate]): the place-list template requires every
 * non-browsable row to carry a distance span and every browsable row to carry a click listener,
 * neither of which applies to favorites browsing — building it would fail with an
 * IllegalArgumentException.
 */
class FavoritesScreen(
    carContext: CarContext,
    private val navigationViewModel: NavigationViewModel,
    private val starredOnly: Boolean = false,
    /** The group whose own level this screen shows, or null for the group level (design D3). */
    private val groupName: String? = null,
    /** The page of this level to show; 0 is the level's first page (design D4). */
    private val page: Int = 0,
    /**
     * Dispatcher of the hop that touches the native client (design D1; spec: auto-map-renderer —
     * "A screen observation resolves its provider off the host thread"). Defaults to
     * [Dispatchers.Default], the production value; injectable so a case can own the hop it asserts.
     */
    private val backgroundDispatcher: CoroutineDispatcher = Dispatchers.Default
) : Screen(carContext) {

    private val scope = carScreenScope("FavoritesScreen")

    private val entryPoint = EntryPointAccessors.fromApplication(
        carContext.applicationContext,
        AutoEntryPoint::class.java
    )
    private val favoritesProvider = entryPoint.autoFavoritesProvider()

    /**
     * Shared-state observations for this screen (spec: auto/screen-observation; design D6):
     * [CarScreenObservations] owns how long the observation lives,
     * [FavoritesScreenObservations] owns what is observed. Started in `onStart`, stopped in
     * `onStop`, so a stopped screen issues no template invalidation and a reorder received while
     * stopped is applied once on the next start (`auto-favorites` — the clarity clause added by this
     * change).
     *
     * Declared before the `init` block on purpose: everything the observation touches is initialized
     * here, never by an `init` body that runs during construction (TODO.md §80).
     */
    private val observations = CarScreenObservations()
    private val screenObservations = FavoritesScreenObservations(
        observations = observations,
        favoritesProvider = favoritesProvider,
        // The store the screen reads is the one the session's warmup opens: one path, one file
        // (issue #995). Passing it here is what lets the observation establish the store itself when
        // no warmup produced its readiness.
        favoritesPath = carContext.applicationContext.filesDir
            .resolve(FAVORITES_FILE)
            .absolutePath,
        backgroundDispatcher = backgroundDispatcher,
        onFavorites = ::onFavorites
    )

    private var favoritesData: Map<String, List<FavoriteLocation>> = emptyMap()

    /**
     * Stored group order (`AutoFavoritesProvider.groupOrder`): the group level's row sequence.
     * Read from its own flow, not from the map's iteration order — a group reorder
     * leaves the map contents equal, so the map flow may not re-emit (spec
     * `auto-favorites` — Group rows follow the stored group order).
     */
    private var groupOrder: List<String> = emptyList()

    /**
     * The stored starred order (`AutoFavoritesProvider.starredOrder`): one sequence
     * spanning all groups, what the starred mode renders. Read from its own flow for
     * the same reason as the group order — the order is not a property the group map
     * can express.
     */
    private var starredOrder: List<StarredFavoriteLocation> = emptyList()

    /**
     * The row capacity this screen presents (spec: `car-list-row-limit`; design D2). Starts at the
     * library default so the first template — which the host may ask for before the query returns —
     * is already bounded, and is replaced by the host's answer on the screen's own scope.
     */
    private var rowCapacity: Int = CarListCapacityReader.LIBRARY_DEFAULT

    /**
     * Whether the favourites store's initialisation attempt has finished (spec: `auto-favorites` —
     * The favourites list distinguishes a loading store from an empty one; design D3). The loading row
     * is shown only while this is false: the store publishes its contents from an empty map, so without
     * it an uninitialised store would be indistinguishable from a store that genuinely holds none.
     */
    private var storeReady = false
    private var loaded = false

    /**
     * Whether the store could not be observed at all (spec `auto-favorites` — A store that cannot be
     * observed is reported, not left loading; issue #995). The loading row means "initialising", a claim
     * the screen cannot keep once its observation ended without a state, so this state renders the
     * unavailable row instead.
     */
    private var storeUnavailable = false

    /**
     * Whether the started period's bound for its first publication has been spent without one
     * (spec `auto-favorites` — A wait that publishes nothing is bounded and offers its own exit;
     * issue #994). The bound is armed where a period begins ([armTheWaitBound]) and cancelled by the
     * first state that arrives ([onFavorites]), so a wait that ended is never reported as spent.
     */
    private var waitExpired = false

    /** The armed bound of the current started period, or `null` before the first start. */
    private var waitBoundJob: Job? = null

    init {
        enableBackNavigation()
        // The favorites, group order and starred order are NOT collected here: they are this
        // screen's shared-state observation and live on the started period (`screenObservations`,
        // started in onStart / stopped in onStop), so a stopped screen never invalidates the host
        // and can never accumulate a second collector per start (spec: auto/screen-observation;
        // design D6).
        lifecycle.addObserver(object : DefaultLifecycleObserver {
            override fun onStart(owner: LifecycleOwner) {
                screenObservations.start()
                // The wait this period begins is bounded from here, not from the store's answer:
                // a publication that never arrives is what the bound exists for (issue #994).
                armTheWaitBound()
                // The capacity is asked once per started period and cached in a field; the template
                // builder never queries the host (design D2 — the read belongs off the host thread,
                // and every screen asks for itself: spec `car-list-row-limit` — Capacity is re-read
                // per screen).
                readRowCapacity()
            }
            override fun onStop(owner: LifecycleOwner) {
                // Every observation ends with the started period (spec: auto/screen-observation —
                // One instance of each observation per started period).
                observations.stop()
                // The bound belongs to the period, so it ends with it too: a bound that outlived its
                // period would report a stopped screen as unavailable (issue #994).
                waitBoundJob?.cancel()
            }
            override fun onDestroy(owner: LifecycleOwner) {
                // A destroy without a stop must not leave an observation running.
                observations.stop()
                // Cancel the screen's own scope (row actions, pushes, the capacity read) so its work
                // does not outlive the screen either.
                scope.cancel()
            }
        })
    }

    /**
     * Ask the host for this screen's row capacity, off the host thread, and re-render with the answer
     * (spec: `car-list-row-limit` — A car list never presents more rows than the host displays; design
     * D2). A host below car API 2, a host whose query fails and an unusable answer all take the
     * library's default instead ([CarListCapacityReader]), which the reader records as a
     * coordinate-free diagnostics line.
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

    /**
     * One emitted list state of the started period (spec: auto/screen-observation; design D6):
     * favourites, the stored group order, the stored starred order and the store's readiness, applied
     * together and rendered in place (spec: auto-favorites — favorites appear without re-entering the
     * screen, and a reorder updates the rows/headers in place).
     *
     * The failed state is the one the observation publishes when it could not produce the others (issue
     * #995): the screen reports the store as unavailable rather than as still loading (spec `auto-favorites`
     * — A store that cannot be observed is reported, not left loading).
     */
    private fun onFavorites(state: FavoritesListState) {
        favoritesData = state.favorites
        groupOrder = state.groupOrder
        starredOrder = state.starredOrder
        storeReady = state.storeReady
        storeUnavailable = state.failed
        loaded = true
        // The state arrived, so the wait ended and its bound owes nothing (issue #994).
        waitBoundJob?.cancel()
        waitExpired = false
        invalidate()
    }

    /**
     * Bound the started period's wait for its first publication (spec `auto-favorites` — A wait that
     * publishes nothing is bounded and offers its own exit; issue #994; `guidelines/UICar.md` §3c).
     *
     * `loaded` is set by the first emission alone, so an observation that never publishes — a fault the
     * seam confines rather than reports, or a store whose initialisation never returns — used to render
     * the loading row until the screen was left. The bound is the third state: after
     * [FAVORITES_WAIT_BOUND_MS] with nothing published the screen reports the store unavailable and
     * offers its own exit ([refreshAction]). The trip is logged once, coordinate-free
     * (`guidelines/Logging.md` §3: counts and flags only).
     */
    private fun armTheWaitBound() {
        waitExpired = false
        waitBoundJob?.cancel()
        waitBoundJob = scope.launch {
            delay(FAVORITES_WAIT_BOUND_MS)
            if (loaded) return@launch
            waitExpired = true
            DiagnosticsLog.log(CAR_SCREEN_DIAG_TAG, "favorites wait spent without a state")
            invalidate()
        }
    }

    /**
     * The bounded wait's exit: end the period's observation and begin it again under a fresh bound, so a
     * wait that published nothing can be retried without leaving the screen (issue #994). `internal` so a
     * case can drive the exit the host's action cannot be clicked from a test.
     */
    internal fun restartTheFavoritesObservation() {
        observations.stop()
        screenObservations.start()
        armTheWaitBound()
        invalidate()
    }

    override fun onGetTemplate(): ListTemplate = carListTemplate(carContext, ::buildTemplate)

    /** Template body; guarded by [carListTemplate] (spec: car-host-fault-isolation). */
    private fun buildTemplate(): ListTemplate {
        val builder = ListTemplate.Builder()
            .setHeader(
                Header.Builder()
                    .setTitle(title())
                    .setStartHeaderAction(Action.BACK)
                    // The wait's exit stands beside back exactly while the bound is spent (issue #994).
                    .apply { if (waitExpired) addEndHeaderAction(refreshAction()) }
                    .build()
            )

        // Five states, in this order (spec: auto-favorites — The favourites list distinguishes a loading
        // store from an empty one; design D3; and — A store that cannot be observed is reported, not left
        // loading, issue #995; and — A wait that publishes nothing is bounded and offers its own exit,
        // issue #994): the unavailable row when the observation could not produce a state or its bound was
        // spent without one; the loading row while nothing has been published or the store is not
        // initialised yet; then either the list or, only for a store that is ready and genuinely empty,
        // the empty state.
        if (storeUnavailable || waitExpired) {
            builder.setSingleList(unavailableList())
            return builder.build()
        }
        if (!loaded || !storeReady) {
            builder.setSingleList(loadingList())
            return builder.build()
        }
        if (favoritesData.isEmpty() && starredOrder.isEmpty()) {
            builder.setSingleList(emptyFavoritesList())
            return builder.build()
        }
        if (starredOnly && starredOrder.isEmpty()) {
            builder.setSingleList(noStarredList())
            return builder.build()
        }

        // The level's rows, capped at the host's capacity, with the remainder behind the final page
        // row (spec: car-list-row-limit — A car list never presents more rows than the host displays;
        // Items beyond the capacity stay reachable). The arithmetic is the mapper's, so the pages
        // partition the level: every item is reachable exactly once.
        val rows = FavoritesScreenMapper.page(levelRows(), capacity = rowCapacity, page = page)
        if (rows.rows.isEmpty()) {
            builder.setSingleList(emptyFavoritesList())
            return builder.build()
        }

        val itemList = ItemList.Builder()
        for (row in rows.rows) {
            itemList.addItem(rowFor(row))
        }
        if (rows.hasFurtherPage) {
            itemList.addItem(pageRow(rows.remaining))
        }
        builder.setSingleList(itemList.build())
        return builder.build()
    }

    /** The header title: the starred wording, the group's own name, or the all-favorites wording. */
    private fun title(): String {
        val group = groupName
        return when {
            starredOnly -> carContext.getString(R.string.starred_favorites)
            group != null -> group
            else -> carContext.getString(R.string.favorites)
        }
    }

    /**
     * The rows of the level this screen shows, in its stored order (spec: auto-favorites — Group rows
     * follow the stored group order / A group row opens that group's favorites / The all-favourites mode
     * lists the starred entry first when there is one; `starred-ordering` for the starred level).
     */
    private fun levelRows(): List<LevelRow> {
        val group = groupName
        return when {
            starredOnly -> starredOrder.map { LevelRow.Favorite(it.favorite) }
            group != null -> favoritesData[group].orEmpty().map { LevelRow.Favorite(it) }
            else -> {
                // The starred level's own entry leads the group level while anything is starred
                // (issue #1111): it is the first row of the level's ordered sequence, so the host's
                // capacity partitions it with the groups instead of it being a fixed header that
                // later pages lose. Nothing starred ⇒ no row, and the starred level keeps its hint.
                val starred = if (starredOrder.isEmpty()) {
                    emptyList()
                } else {
                    listOf(LevelRow.Starred(starredOrder.size))
                }
                starred + orderedGroupNames(groupOrder, favoritesData.keys).mapNotNull { name ->
                    val favorites = favoritesData[name].orEmpty()
                    if (favorites.isEmpty()) {
                        // A group holding no favorites is not listed on the car, because no car
                        // affordance can move a favorite into one (spec: auto-favorites — A group
                        // holding no favorites is not listed).
                        null
                    } else {
                        LevelRow.Group(name = name, count = favorites.size)
                    }
                }
            }
        }
    }

    /**
     * One row of a level: the starred entry on the group level, a group row on the group level, a
     * favorite row on every level.
     */
    private sealed interface LevelRow {
        data class Starred(val count: Int) : LevelRow
        data class Group(val name: String, val count: Int) : LevelRow
        data class Favorite(val favorite: FavoriteLocation) : LevelRow
    }

    /**
     * Render one level row: the starred entry opens the starred level, a group opens its own level, a
     * favorite starts the destination picker.
     */
    private fun rowFor(row: LevelRow): Row = when (row) {
        is LevelRow.Starred -> starredRow(row.count)
        is LevelRow.Group -> groupRow(row)
        is LevelRow.Favorite -> favoriteRow(row.favorite)
    }

    /**
     * The starred level's entry: the starred wording and its count, under the same
     * [R.plurals.favorite_count] wording the group rows use, so the two levels stay at parity. The
     * tap pushes the starred level through [armScreenPush] (design D3/D6), so a failing push is a
     * logged no-op and not a host fault (issue #1111, spec: auto-favorites — The all-favourites mode
     * lists the starred entry first when there is one).
     */
    private fun starredRow(count: Int): Row = Row.Builder()
        .setTitle(carContext.getString(R.string.starred_favorites))
        .addText(
            carContext.resources.getQuantityString(
                R.plurals.favorite_count,
                count,
                count
            )
        )
        .setOnClickListener {
            Log.d(TAG, "Starred level selected")
            armScreenPush(carContext, scope, "FavoritesScreen (starred)") {
                FavoritesScreen(
                    carContext = carContext,
                    navigationViewModel = navigationViewModel,
                    starredOnly = true,
                    backgroundDispatcher = backgroundDispatcher
                )
            }
        }
        .build()

    /**
     * A group row: the group name and the favorite count under the wording the phone's group card
     * uses (`plurals/favorite_count`), so the two surfaces stay at parity by construction. No color
     * indicator — a car list row carries no tinted background (spec: auto-favorites — Group headers
     * shown).
     *
     * The tap pushes the group's own level through [armScreenPush] (design D3/D6), so the push leaves
     * the host's click callback and a failing push is confined to a logged no-op.
     */
    private fun groupRow(row: LevelRow.Group): Row = Row.Builder()
        .setTitle(row.name)
        .addText(
            carContext.resources.getQuantityString(
                R.plurals.favorite_count,
                row.count,
                row.count
            )
        )
        .setOnClickListener {
            Log.d(TAG, "Group selected: ${row.name}")
            armScreenPush(carContext, scope, "FavoritesScreen (group)") {
                FavoritesScreen(
                    carContext = carContext,
                    navigationViewModel = navigationViewModel,
                    groupName = row.name,
                    backgroundDispatcher = backgroundDispatcher
                )
            }
        }
        .build()

    /**
     * A favorite row. Row tap selects the favorite (rows with a click listener must not also carry
     * row actions — ROW_CONSTRAINTS_SIMPLE); the group the favorite belongs to is the level it is
     * listed on.
     */
    private fun favoriteRow(favorite: FavoriteLocation): Row = Row.Builder()
        .setTitle(favorite.name ?: carContext.getString(R.string.unnamed_favorite))
        .addText(FavoritesScreenMapper.buildDescription(favorite))
        .setOnClickListener {
            Log.d(TAG, "Favorite selected: ${favorite.name}")
            navigationViewModel.navigateTo(
                favorite.lat,
                favorite.lon,
                origin = SurfaceOrigin.CAR
            )
        }
        .build()

    /**
     * The final page row of a level that holds more rows than the host displays: it names how many
     * items are left and opens the next slice of the same ordered sequence (spec:
     * `car-list-row-limit` — The final row opens the next page).
     *
     * The next page is a pushed screen of the same level, so the host's back navigation returns to the
     * page that opened it (spec: "Back navigation returns to the previous page").
     */
    private fun pageRow(remaining: Int): Row = Row.Builder()
        .setTitle(carContext.getString(R.string.more_items, remaining))
        .setOnClickListener {
            Log.d(TAG, "Opening the next favorites page: $remaining more")
            armScreenPush(carContext, scope, "FavoritesScreen (page)") {
                FavoritesScreen(
                    carContext = carContext,
                    navigationViewModel = navigationViewModel,
                    starredOnly = starredOnly,
                    groupName = groupName,
                    page = page + 1,
                    backgroundDispatcher = backgroundDispatcher
                )
            }
        }
        .build()

    /** The loading row of an uninitialised store (spec: auto-favorites). */
    private fun loadingList(): ItemList = ItemList.Builder()
        .addItem(Row.Builder().setTitle(carContext.getString(R.string.loading)).build())
        .build()

    /**
     * The store whose observation failed, its one retry included (spec `auto-favorites` — A store that
     * cannot be observed is reported, not left loading; issue #995).
     */
    private fun unavailableList(): ItemList = ItemList.Builder()
        .addItem(
            Row.Builder()
                .setTitle(carContext.getString(R.string.favorites_unavailable))
                .addText(carContext.getString(R.string.favorites_unavailable_hint))
                .build()
        )
        .build()

    /** A ready store that genuinely holds nothing (spec: auto-favorites — Empty favorites state). */
    private fun emptyFavoritesList(): ItemList = ItemList.Builder()
        .addItem(
            Row.Builder()
                .setTitle(carContext.getString(R.string.no_favorites_saved))
                .addText(carContext.getString(R.string.favorites_save_hint))
                .build()
        )
        .build()

    /** The starred level with nothing starred: its own hint, not the empty-store wording. */
    private fun noStarredList(): ItemList = ItemList.Builder()
        .addItem(
            Row.Builder()
                .setTitle(carContext.getString(R.string.no_starred_favorites))
                .addText(carContext.getString(R.string.starred_hint))
                .build()
        )
        .build()

    /**
     * The spent wait's exit (spec `auto-favorites` — A wait that publishes nothing is bounded and offers
     * its own exit; issue #994): one titled header action that stops the period's observation and starts
     * it again under a fresh bound.
     */
    private fun refreshAction(): Action = Action.Builder()
        .setTitle(carContext.getString(R.string.refresh))
        .setOnClickListener { restartTheFavoritesObservation() }
        .build()

    companion object {
        private const val TAG = "FavoritesScreen"

        /**
         * How long a started period may wait for its first publication before the screen reports the
         * store unavailable (`guidelines/UICar.md` §3c — a wait the driver can see and leave). Long enough
         * that a slow store is still a slow store, short enough that the loading row is never terminal.
         */
        internal const val FAVORITES_WAIT_BOUND_MS = 8_000L
    }
}
