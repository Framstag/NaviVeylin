package com.naviveylin.platform.mapmanager

import android.app.Application
import androidx.test.core.app.ApplicationProvider
import androidx.lifecycle.viewModelScope
import com.framstag.libosmscout.client.AvailableMapEntry
import com.framstag.libosmscout.client.FakeMapDownloadManager
import com.framstag.libosmscout.client.MapProvider
import com.naviveylin.core.runtime.BasemapReloadNotifier
import com.naviveylin.data.AssetCopier
import com.naviveylin.data.HttpUrlFetcher
import com.naviveylin.mapsource.MapSourceRegistry
import com.naviveylin.mapsource.MapStorageManager
import com.naviveylin.settings.SettingsStorage
import com.naviveylin.test.MainDispatcherRule
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.Job
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.nio.file.Files
import java.nio.file.Path
import java.nio.file.Paths

/**
 * The basemap directory belongs to the map manager's basemap section, never to the regional
 * installed-map list or its actions.
 *
 * Spec: map-updates — "The basemap overlay is not listed as an installed map" (issue #1790).
 */
@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
class MapManagerBasemapExclusionTest {

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    private lateinit var application: Application
    private lateinit var storageManager: MapStorageManager
    private lateinit var settings: SettingsStorage
    private lateinit var downloadManager: FakeMapDownloadManager

    @Before
    fun setUp() {
        application = ApplicationProvider.getApplicationContext()
        storageManager = MapStorageManager(application)
        storageManager.mapsRootDir.toFile().deleteRecursively()
        settings = SettingsStorage(application)
        AssetCopier(application).stylesheetsDirectory().deleteRecursively()
    }

    @Test
    fun theBasemapDirectoryIsNotListedAsAnInstalledMap() = runTest(mainDispatcherRule.dispatcher) {
        val basemap = installMap("basemap", goldenTypesDat())
        val region = installMap("berlin", goldenTypesDat())
        declareTypes("highway_motorway", "natural_peak", "place_city", "amenity_theatre", "shop_bakery")

        val viewModel = viewModel(listOf(basemap.toString(), region.toString()))
        viewModel.refreshInstalledMaps()
        advanceUntilIdle()

        assertFalse(
            "the basemap directory is not one of the regional installed maps",
            viewModel.uiState.value.installedMapPaths.contains(basemap.toString())
        )
        assertFalse(
            "the basemap is not judged against the regional stylesheet",
            viewModel.uiState.value.installedTypeShortfalls.containsKey(basemap.toString())
        )
        assertTrue(
            "the regional map beside the basemap stays installed",
            viewModel.uiState.value.installedMapPaths.contains(region.toString())
        )
        assertTrue(
            "and carries its own shortfall",
            viewModel.uiState.value.installedTypeShortfalls.containsKey(region.toString())
        )
        assertTrue(
            "no synthetic regional row is built for the basemap",
            viewModel.uiState.value.availableEntries.none { it.name.equals("basemap", ignoreCase = true) }
        )
    }

    @Test
    fun theRegionalDeleteActionDoesNotDeleteTheBasemap() = runTest(mainDispatcherRule.dispatcher) {
        val basemap = installMap("basemap", goldenTypesDat())

        val viewModel = viewModel(listOf(basemap.toString()))
        viewModel.deleteMap("basemap")
        advanceUntilIdle()

        assertTrue("the basemap directory stays in place", Files.exists(basemap))
        assertTrue(
            "the regional delete never asks the native map manager to remove the basemap",
            downloadManager.deleted.isEmpty()
        )
    }

    @Test
    fun theRegionalDownloadActionDoesNotDownloadTheBasemap() = runTest(mainDispatcherRule.dispatcher) {
        val basemap = installMap("basemap", goldenTypesDat())

        val viewModel = viewModel(listOf(basemap.toString()))
        val entry = AvailableMapEntry(
            "basemap",
            emptyList(),
            "Installed map",
            MapProvider("karry.cz", "http://127.0.0.1:1", ""),
            0L,
            "",
            0L,
            -1
        )
        viewModel.downloadMap(entry)
        advanceUntilIdle()

        assertTrue(
            "the regional download path never targets the basemap",
            downloadManager.downloadRequests.isEmpty()
        )
        assertTrue(
            "and no regional download state is published for it",
            viewModel.uiState.value.downloadingNames.isEmpty()
        )
    }

    private suspend fun viewModel(installedDirectories: List<String>): MapManagerViewModel {
        val provider = MapProvider("karry.cz", "http://127.0.0.1:1", "")
        val registry = MapSourceRegistry(settings, provider, HttpUrlFetcher())
        downloadManager = FakeMapDownloadManager(installedDirs = { installedDirectories })
        val viewModel = mapManagerViewModelForTest(
            application,
            downloadManager,
            storageManager,
            provider,
            settings,
            registry,
            BasemapReloadNotifier()
        )
        viewModel.viewModelScope.coroutineContext[Job]?.children?.toList()?.forEach { it.join() }
        viewModel.ioDispatcher = mainDispatcherRule.dispatcher
        return viewModel
    }

    /** Write the mirrored stylesheet the detector reads its declared names from. */
    private fun declareTypes(vararg names: String) {
        val stylesheet = AssetCopier(application).stylesheetsDirectory()
            .toPath()
            .resolve("map.ost")
        Files.createDirectories(stylesheet.parent)
        Files.write(stylesheet, names.joinToString("\n") { "TYPE $it" }.toByteArray())
    }

    /** An installed database directory holding the fixture's `types.dat`. */
    private fun installMap(directoryName: String, typesFile: Path): Path {
        val directory = storageManager.mapsRootDir.resolve(directoryName)
        Files.createDirectories(directory)
        Files.write(directory.resolve("map.lib"), ByteArray(32))
        Files.copy(typesFile, directory.resolve("types.dat"))
        return directory
    }

    /** The real database `types.dat` this suite judges. */
    private fun goldenTypesDat(): Path {
        val bytes = Files.readAllBytes(
            Paths.get("src/main/cpp/libosmscout/Tests/data/testregion/types.dat")
        )
        val copy = Files.createTempFile("golden-types", ".dat")
        Files.write(copy, bytes)
        copy.toFile().deleteOnExit()
        return copy
    }
}
