package com.naviveylin.platform.map

import com.naviveylin.mapcanvas.MapRenderer
import com.naviveylin.mapcanvas.mapCanvasLifecycleObserver

import android.content.Context
import android.graphics.Bitmap
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleOwner
import androidx.test.core.app.ApplicationProvider
import com.framstag.libosmscout.client.FakeOSMScoutClient
import com.naviveylin.core.diagnostics.DiagnosticsLog
import com.naviveylin.core.platform.RenderBitmapPool
import com.naviveylin.core.runtime.BasemapReloadNotifier
import com.naviveylin.core.runtime.NativeTileDataCache
import com.naviveylin.core.runtime.TileCacheConfig
import com.naviveylin.data.AssetCopier
import com.naviveylin.settings.DarkModeController
import com.naviveylin.data.FavoriteRepository
import com.naviveylin.searchaddress.SearchHistoryRepository
import com.naviveylin.settings.SettingsStorage
import com.naviveylin.data.ViewportStorage
import com.naviveylin.feature.share.SharedLocationHandler
import com.naviveylin.location.LocationService
import com.naviveylin.navigation.CarSessionPresenceImpl
import com.naviveylin.test.MainDispatcherRule
import com.naviveylin.ui.settings.SettingsController
import java.io.File
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.runTest
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import com.naviveylin.mapstate.MapCanvasViewModel
import com.naviveylin.mapstate.applyRenderedFrame
import com.naviveylin.mapstate.cancelScopeForTest
import com.naviveylin.mapstate.renderMap
import com.naviveylin.mapstate.setMapRendererForTest
import com.naviveylin.mapstate.setScreenSize
import com.naviveylin.mapstate.showMapDuringCarSession
import com.naviveylin.mapstate.updateMagnification

/**
 * Phone UI-hidden render storage release (spec: `app-memory-budget` — Phone render storage
 * is released when the UI is hidden): ON_STOP releases the renderer's tile cache, frame
 * buffers, emitted frame and pooled idle targets, drops the displayed bitmap, and leaves the
 * shared native tile-data cache untouched so a live car surface keeps rendering.
 *
 * A real [MapRenderer] and the screen's lifecycle observer are driven directly; no database
 * is opened, so each render is counted on the client.
 */
@RunWith(RobolectricTestRunner::class)
@OptIn(ExperimentalCoroutinesApi::class)
class MapCanvasLifecycleTest {

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    private lateinit var context: Context
    private lateinit var client: FakeOSMScoutClient
    private lateinit var presence: CarSessionPresenceImpl
    private lateinit var renderer: MapRenderer
    private lateinit var rendererScope: CoroutineScope
    private lateinit var viewModel: MapCanvasViewModel
    private lateinit var logFile: File

    private val owner = object : LifecycleOwner {
        override val lifecycle: Lifecycle
            get() = throw UnsupportedOperationException("the observer ignores its source")
    }

    @Before
    fun setUp() {
        RenderBitmapPool.resetForTest()
        NativeTileDataCache.resetForTest()
        context = ApplicationProvider.getApplicationContext()
        client = FakeOSMScoutClient()
        presence = CarSessionPresenceImpl()
        val settings = SettingsStorage(context)
        settings.ioDispatcher = mainDispatcherRule.dispatcher
        viewModel = MapCanvasViewModel(
            viewportStorage = ViewportStorage(context),
            settingsController = SettingsController(settings),
            assetCopier = AssetCopier(context),
            client = client,
            favoriteRepository = FavoriteRepository(client),
            searchHistoryRepository = SearchHistoryRepository(context).also {
                it.defaultDispatcher = mainDispatcherRule.dispatcher
            },
            locationService = LocationService(context),
            darkModeController = DarkModeController(settings),
            sharedLocationHandler = SharedLocationHandler(),
            basemapReloadNotifier = BasemapReloadNotifier(),
            carSessionPresence = presence,
            context = context
        )
        viewModel.defaultDispatcher = mainDispatcherRule.dispatcher
        viewModel.setScreenSize(SCREEN_W, SCREEN_H)
        viewModel.updateMagnification(MAG)

        rendererScope = CoroutineScope(SupervisorJob() + mainDispatcherRule.dispatcher)
        renderer = MapRenderer(client, 320.0, rendererScope)
        renderer.screenWidth = SCREEN_W
        renderer.screenHeight = SCREEN_H
        viewModel.setMapRendererForTest(renderer)

        logFile = File(context.filesDir, "diagnostics/ui-lifecycle-${System.nanoTime()}.log")
        DiagnosticsLog.reset()
        DiagnosticsLog.initForTest(logFile)
    }

    @After
    fun tearDown() {
        viewModel.cancelScopeForTest()
        renderer.shutdown()
        rendererScope.cancel()
        DiagnosticsLog.reset()
        NativeTileDataCache.resetForTest()
        RenderBitmapPool.resetForTest()
        logFile.parentFile?.deleteRecursively()
    }

    private fun FakeOSMScoutClient.renderCountTotal() =
        renderCount.get() + renderWithRouteAndPoisCount.get()

    private fun observer() = mapCanvasLifecycleObserver(context, viewModel)

    private fun Lifecycle.emit(event: Lifecycle.Event) {
        observer().onStateChanged(owner, event)
    }

    private suspend fun TestScope.renderFrame() {
        viewModel.renderMap()
        advanceUntilIdle()
        val frame = renderer.frameFlow.value
        check(frame.bitmap != null) { "no frame bitmap emitted" }
        viewModel.applyRenderedFrame(frame)
        advanceUntilIdle()
    }

    @Test
    fun uiHiddenReleasesPhoneRenderStorage() = runTest(mainDispatcherRule.dispatcher) {
        val idle = RenderBitmapPool.acquire(16, 16)
        RenderBitmapPool.release(idle)
        assertEquals("an idle pooled target is retained for the next render", 1, RenderBitmapPool.freeCount(16, 16))

        renderFrame()
        assertTrue("the tile path must have cached tiles", renderer.tileCacheSize() > 0)
        assertNotNull("a rendered frame is displayed", viewModel.uiState.value.renderedBitmap)

        observer().onStateChanged(owner, Lifecycle.Event.ON_STOP)
        advanceUntilIdle()

        assertNull("the displayed frame is dropped", viewModel.uiState.value.renderedBitmap)
        assertEquals("the phone tile cache is released", 0, renderer.tileCacheSize())
        assertNull("the emitted frame is released", renderer.frameFlow.value.bitmap)
        assertEquals("pooled idle targets are released", 0, RenderBitmapPool.freeCount(16, 16))
        val release = DiagnosticsLog.readEntries().filter { it.contains("phone render storage released") }
        assertEquals("the release is recorded once", 1, release.size)
        assertTrue(
            "the record names frame buffers and the untouched shared cache: $release",
            release.single().contains("frameBuffers=") &&
                release.single().contains("shared native tile-data cache untouched")
        )
    }

    @Test
    fun uiHiddenKeepsNativeTileCache() = runTest(mainDispatcherRule.dispatcher) {
        assertEquals(
            TileCacheConfig.APPLIED,
            NativeTileDataCache.apply(client, NativeTileDataCache.PHONE_TILES)
        )
        renderFrame()

        observer().onStateChanged(owner, Lifecycle.Event.ON_STOP)
        advanceUntilIdle()

        assertEquals("phone render storage is released", 0, renderer.tileCacheSize())
        assertEquals(
            "the native cache capacity is never reconfigured",
            listOf(NativeTileDataCache.PHONE_TILES),
            client.nativeDataCacheSizes
        )
        assertEquals(
            "the native cache capacity stands",
            NativeTileDataCache.PHONE_TILES,
            NativeTileDataCache.currentCapacity(client)
        )
    }

    @Test
    fun uiHiddenReleasesEvenWithCarSessionActive() = runTest(mainDispatcherRule.dispatcher) {
        assertEquals(
            TileCacheConfig.APPLIED,
            NativeTileDataCache.apply(client, NativeTileDataCache.PHONE_TILES)
        )
        presence.setActive(true)
        advanceUntilIdle()
        assertTrue("the car session is active", viewModel.carSessionActive)

        viewModel.showMapDuringCarSession()
        advanceUntilIdle()
        renderFrame()
        assertNotNull("the phone map is displayed during the session", viewModel.uiState.value.renderedBitmap)
        assertTrue("the phone renderer holds tiles", renderer.tileCacheSize() > 0)

        observer().onStateChanged(owner, Lifecycle.Event.ON_STOP)
        advanceUntilIdle()

        assertNull("the displayed frame is dropped", viewModel.uiState.value.renderedBitmap)
        assertEquals("the phone tile cache is released", 0, renderer.tileCacheSize())
        assertEquals(
            "the shared native cache is untouched for the live car surface",
            listOf(NativeTileDataCache.PHONE_TILES),
            client.nativeDataCacheSizes
        )
        assertTrue("the car session stays active", viewModel.carSessionActive)
    }

    @Test
    fun resumeAfterUiHiddenRendersFreshFrame() = runTest(mainDispatcherRule.dispatcher) {
        renderFrame()
        observer().onStateChanged(owner, Lifecycle.Event.ON_STOP)
        advanceUntilIdle()
        assertNull("the displayed frame was released", viewModel.uiState.value.renderedBitmap)

        observer().onStateChanged(owner, Lifecycle.Event.ON_RESUME)
        advanceUntilIdle()
        val rendersBefore = client.renderCountTotal()
        renderFrame()

        assertTrue(
            "the next frame renders from scratch",
            client.renderCountTotal() > rendersBefore
        )
        assertNotNull("the fresh frame is displayed", viewModel.uiState.value.renderedBitmap)
        assertTrue("fresh render storage is cached", renderer.tileCacheSize() > 0)
    }

    companion object {
        private const val SCREEN_W = 1080
        private const val SCREEN_H = 1920
        private const val MAG = 14.0
    }
}
