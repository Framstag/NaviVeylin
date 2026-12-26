package com.naviveylin.platform.map

import androidx.lifecycle.viewModelScope
import androidx.test.core.app.ApplicationProvider
import com.framstag.libosmscout.client.FakeOSMScoutClient
import com.naviveylin.core.runtime.BasemapReloadNotifier
import com.naviveylin.core.runtime.FreeDrivingStatusProvider
import com.naviveylin.data.AssetCopier
import com.naviveylin.settings.DarkModeController
import com.naviveylin.data.FavoriteRepository
import com.naviveylin.searchaddress.SearchHistoryRepository
import com.naviveylin.settings.SettingsStorage
import com.naviveylin.data.ViewportStorage
import com.naviveylin.feature.share.SharedLocationHandler
import com.naviveylin.location.LocationService
import com.naviveylin.navigation.DrivingModeProviderImpl
import com.naviveylin.test.MainDispatcherRule
import com.naviveylin.test.ViewModelUnderTestRegistry
import com.naviveylin.ui.settings.SettingsController
import kotlin.coroutines.EmptyCoroutineContext
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.Job
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.withContext
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.FixMethodOrder
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.junit.runners.MethodSorters
import org.robolectric.RobolectricTestRunner
import com.naviveylin.mapstate.MapCanvasViewModel
import com.naviveylin.mapstate.cancelScopeForTest

/**
 * The pair that holds the rule's ViewModel teardown contract (spec `unit-test-suite-runtime` — A finished
 * case's ViewModel is joined before Main is restored).
 *
 * Case `a…` builds a [MapCanvasViewModel] and returns while a Default-backed coroutine of its `viewModelScope`
 * keeps dispatching through `Dispatchers.Main` from a real thread. Case `b…` asserts the invariant both cases
 * depend on: the finished case's ViewModel scope is no longer active when the next case installs Main, and the
 * teardown waited for a cancel that returns immediately.
 */
@RunWith(RobolectricTestRunner::class)
@OptIn(ExperimentalCoroutinesApi::class)
@FixMethodOrder(MethodSorters.NAME_ASCENDING)
class MapCanvasViewModelTeardownTest {

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    private fun newViewModel(): MapCanvasViewModel {
        val context = ApplicationProvider.getApplicationContext<android.content.Context>()
        val client = FakeOSMScoutClient()
        return MapCanvasViewModel(
            viewportStorage = ViewportStorage(context),
            settingsController = SettingsController(SettingsStorage(context)),
            assetCopier = AssetCopier(context),
            client = client,
            favoriteRepository = FavoriteRepository(client),
            searchHistoryRepository = SearchHistoryRepository(context).also {
                it.defaultDispatcher = mainDispatcherRule.dispatcher
            },
            locationService = LocationService(context),
            darkModeController = DarkModeController(SettingsStorage(context)),
            sharedLocationHandler = SharedLocationHandler(),
            basemapReloadNotifier = BasemapReloadNotifier(),
            drivingModeProvider = DrivingModeProviderImpl(),
            freeDrivingStatusProvider = FreeDrivingStatusProvider(),
            context = context,
        ).also { it.defaultDispatcher = mainDispatcherRule.dispatcher }
    }

    @Test
    fun aCaseThatEndsWithAViewModelLeakingMainWork() = runTest(mainDispatcherRule.dispatcher) {
        val viewModel = newViewModel()
        val scope = viewModel.viewModelScope
        val scopeJob = scope.coroutineContext[Job]!!
        val leaked: Job = scope.launch(Dispatchers.Default) {
            while (true) {
                Dispatchers.Main.dispatch(EmptyCoroutineContext, Runnable { })
                delay(2)
            }
        }
        val uninterruptibleTail: Job = scope.launch(Dispatchers.Default) {
            withContext(NonCancellable) { delay(150) }
        }
        viewModelBuiltByTheFirstCase = viewModel
        scopeJobOfTheFirstCase = scopeJob
        tailOfTheFirstCase = uninterruptibleTail
        assertTrue("the case ends with the ViewModel's Main work in flight", leaked.isActive)
        assertFalse("the case ends before its uninterruptible tail finished", uninterruptibleTail.isCompleted)
    }

    @Test
    fun bTheFinishedCasesViewModelIsStoppedBeforeMainIsRestored() = runTest(mainDispatcherRule.dispatcher) {
        assertNotNull("the first case must have built a view model", viewModelBuiltByTheFirstCase)
        val viewModel = viewModelBuiltByTheFirstCase!!
        try {
            assertFalse(
                "the finished case's ViewModel scope must be stopped before the next case installs Main",
                scopeJobOfTheFirstCase!!.isActive
            )
            assertTrue(
                "the teardown must wait for the case's work — a cancel alone returns before the tail finished",
                tailOfTheFirstCase?.isCompleted == true
            )
            assertEquals(
                "the teardown must not report a ViewModel outliving it",
                0,
                ViewModelUnderTestRegistry.viewModelsThatOutlivedTheirTeardownForTest()
            )
        } finally {
            viewModel.cancelScopeForTest()
        }
        var ranOnMain = false
        withContext(Dispatchers.Main) { ranOnMain = true }
        assertTrue("Main is usable again in the neighbouring case", ranOnMain)
    }

    private companion object {
        /** The view model the first case builds; read by the second, which is the guard. */
        var viewModelBuiltByTheFirstCase: MapCanvasViewModel? = null

        /** The finished ViewModel scope whose inactivity is the guard. */
        var scopeJobOfTheFirstCase: Job? = null

        /** The uninterruptible tail of that scope's work, whose completion is the proof of the join. */
        var tailOfTheFirstCase: Job? = null
    }
}
