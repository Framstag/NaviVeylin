package com.naviveylin.platform.map
import com.naviveylin.core.runtime.BasemapReloadNotifier

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import com.framstag.libosmscout.client.FakeOSMScoutClient
import com.naviveylin.R
import com.naviveylin.data.AssetCopier
import com.naviveylin.settings.DarkModeController
import com.naviveylin.data.FavoriteRepository
import com.naviveylin.searchaddress.SearchHistoryRepository
import com.naviveylin.settings.SettingsStorage
import com.naviveylin.ui.settings.SettingsController
import com.naviveylin.data.ViewportStorage
import com.naviveylin.location.LocationService
import com.naviveylin.feature.share.SharedLocationHandler
import com.naviveylin.test.MainDispatcherRule
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.test.runTest
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import com.naviveylin.mapstate.MapCanvasViewModel
import com.naviveylin.mapstate.addSelectedToFavorites
import com.naviveylin.mapstate.cancelScopeForTest
import com.naviveylin.mapstate.onLongPress

/**
 * Verifies the details-sheet "Add to Favorites" flow: creating a brand-new
 * group succeeds, and a "new group" name that already exists shows an error
 * instead of silently adding the favorite.
 */
@RunWith(RobolectricTestRunner::class)
class MapCanvasViewModelFavAddTest {

    private lateinit var context: Context
    private lateinit var client: FakeOSMScoutClient
    private var viewModel: MapCanvasViewModel? = null

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        client = FakeOSMScoutClient()
    }

    @After
    fun tearDown() {
        viewModel?.cancelScopeForTest()
        viewModel = null
    }

    private suspend fun createViewModel(): Pair<MapCanvasViewModel, FavoriteRepository> {
        val favRepo = FavoriteRepository(client)
        favRepo.defaultDispatcher = mainDispatcherRule.dispatcher
        favRepo.init(context.filesDir.absolutePath + "/fav-add-test.json")
        val vm = MapCanvasViewModel(
            viewportStorage = ViewportStorage(context),
            settingsController = SettingsController(SettingsStorage(context)),
            assetCopier = AssetCopier(context),
            client = client,
            favoriteRepository = favRepo,
            searchHistoryRepository = SearchHistoryRepository(context).also { it.defaultDispatcher = mainDispatcherRule.dispatcher },
            locationService = LocationService(context),
            darkModeController = DarkModeController(SettingsStorage(context)),
            sharedLocationHandler = SharedLocationHandler(),
            basemapReloadNotifier = BasemapReloadNotifier(),
            context = context
        )
        vm.defaultDispatcher = mainDispatcherRule.dispatcher
        viewModel = vm
        return vm to favRepo
    }

    private suspend fun selectLocation(viewModel: MapCanvasViewModel) {
        viewModel.onLongPress(51.5, 7.4)
        viewModel.uiState.first { it.selectedLocation != null }
    }

    @Test
    fun addToFavoritesWithNewGroupCreatesGroupAndFavorite() = runTest(mainDispatcherRule.dispatcher) {
        val (viewModel, favRepo) = createViewModel()
        selectLocation(viewModel)

        viewModel.addSelectedToFavorites("NewGroup", "My Place", isNewGroup = true)

        viewModel.uiState.first { it.snackbarMessage != null }
        assertEquals(
            context.getString(R.string.favorite_added_to_group, "NewGroup"),
            viewModel.uiState.value.snackbarMessage
        )
        val groups = favRepo.favorites.value
        assertEquals(listOf("NewGroup"), groups.keys.toList())
        assertEquals("My Place", groups["NewGroup"]?.first()?.name)
    }

    @Test
    fun addToFavoritesWithDuplicateNewGroupNameShowsError() = runTest(mainDispatcherRule.dispatcher) {
        val (viewModel, favRepo) = createViewModel()
        assertTrue(favRepo.addGroup("Home"))
        selectLocation(viewModel)

        viewModel.addSelectedToFavorites("Home", "Dupe", isNewGroup = true)

        viewModel.uiState.first { it.snackbarMessage != null }
        assertEquals(
            context.getString(R.string.group_already_exists, "Home"),
            viewModel.uiState.value.snackbarMessage
        )
        assertTrue(favRepo.favorites.value["Home"].isNullOrEmpty())
    }
}
