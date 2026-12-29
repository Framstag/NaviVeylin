package com.naviveylin.platform.mapmanager

import android.app.Application
import androidx.test.core.app.ApplicationProvider
import com.framstag.libosmscout.client.AvailableMapEntry
import com.framstag.libosmscout.client.FakeMapDownloadManager
import com.framstag.libosmscout.client.FakeOSMScoutClient
import com.framstag.libosmscout.client.MapDownloadManager
import com.framstag.libosmscout.client.MapProvider
import com.naviveylin.core.diagnostics.EngineTimeSource
import com.naviveylin.core.mapsource.MapSourceMarker
import com.naviveylin.core.mapsource.port.MapSource
import com.naviveylin.core.mapsource.port.MapSourceKind
import com.naviveylin.core.mapsource.port.MapSourceRecord
import com.naviveylin.core.mapsource.port.RepositoryFailure
import com.naviveylin.core.mapsource.port.RepositoryFetcher
import com.naviveylin.core.mapsource.port.TextFetch
import com.naviveylin.core.runtime.BasemapReloadNotifier
import com.naviveylin.data.FakeRepositoryServer
import com.naviveylin.mapsource.BasemapRegistrar
import com.naviveylin.mapsource.MapSourceRegistry
import com.naviveylin.mapsource.MapStorageManager
import com.naviveylin.mapsource.MapUpdates
import com.naviveylin.settings.AppSettings
import com.naviveylin.settings.SettingsStorage
import com.naviveylin.settings.withSelectedMapSource
import com.naviveylin.test.MainDispatcherRule
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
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
 * Unit tests for what a map-source switch leaves on the map manager screen.
 *
 * Specs: map-source-selection — "A source switch replaces the previous source's listing and update state".
 */
@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
class MapManagerSourceSwitchResetTest {

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    private val version = MapDownloadManager.DATABASE_FORMAT_VERSION
    private lateinit var context: Application
    private lateinit var storageManager: MapStorageManager
    private lateinit var settings: SettingsStorage
    private lateinit var downloadManager: FakeMapDownloadManager
    private val provider = MapProvider("karry.cz", "https://osmscout.karry.cz", "")

    private val baseUrlA = "https://old.example/repo"
    private val baseUrlB = "https://new.example/repo"
    private val repositoryA = MapSource.repository(baseUrlA)
    private val repositoryB = MapSource.repository(baseUrlB)
    private val berlin = listOf("europe", "germany", "berlin")
    private val hamburg = listOf("europe", "germany", "hamburg")

    private var now = 1_756_000_000_000L
    private val timeSource = EngineTimeSource { now }

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        Paths.get(context.filesDir.absolutePath, "maps").toFile().deleteRecursively()
        storageManager = MapStorageManager(context)
        settings = SettingsStorage(context)
    }

    @Test
    fun switchToRepositoryClearsProviderListing() = runTest(mainDispatcherRule.dispatcher) {
        val serverB = FakeRepositoryServer(baseUrlB, version)
        serverB.serveIndex(listOf(berlin))
        val providerEntry = AvailableMapEntry(
            "karry-map", emptyList(), "Provider map", provider, 10L, "", 0L, -1
        )
        downloadManager = FakeMapDownloadManager(
            installedDirs = { emptyList() },
            availableMaps = listOf(providerEntry)
        )
        val viewModel = viewModel(
            activeSource = MapSource.BuiltInProvider,
            fetcher = serverB,
            servers = listOf(baseUrlB to serverB)
        )

        viewModel.refreshAvailableMaps()
        advanceUntilIdle()
        assertTrue(
            "the provider listing is shown before the switch",
            viewModel.uiState.value.availableEntries.any { it.name == "karry-map" }
        )

        viewModel.selectSource(repositoryB)
        advanceUntilIdle()

        val names = viewModel.uiState.value.availableEntries.map { it.name }
        assertFalse("no entry of the previous source remains", names.contains("karry-map"))
        assertTrue("the new repository's leaf is listed", names.contains("Berlin"))
    }

    @Test
    fun switchToRepositoryResetsUpdateStateAndChecksNewSource() = runTest(mainDispatcherRule.dispatcher) {
        val serverA = FakeRepositoryServer(baseUrlA, version)
        val serverB = FakeRepositoryServer(baseUrlB, version)
        serverA.serveIndex(listOf(berlin))
        serverA.serveSlot(berlin)
        serverB.serveIndex(listOf(hamburg))
        serverB.serveSlot(hamburg)
        val fetcher = routingFetcher(baseUrlA to serverA, baseUrlB to serverB)
        val installedDirs = mutableListOf(storageManager.mapsRootDir.resolve("europe-germany-berlin").toString())
        downloadManager = FakeMapDownloadManager(installedDirs = { installedDirs.toList() })
        installRepositoryMap("europe-germany-berlin", baseUrlA)
        settings.save(AppSettings().withSelectedMapSource(repositoryA))
        val scheduler = StandardTestDispatcher(testScheduler)
        settings.ioDispatcher = scheduler
        val updates = MapUpdates(
            settingsStorage = settings,
            sourceRegistry = MapSourceRegistry(settings, provider, fetcher),
            storageManager = storageManager,
            fetcher = fetcher,
            timeSource = timeSource
        ).apply { ioDispatcher = scheduler }
        val viewModel = mapManagerViewModelForTest(
            context,
            downloadManager,
            storageManager,
            provider,
            settings,
            MapSourceRegistry(settings, provider, fetcher),
            BasemapReloadNotifier(),
            BasemapRegistrar(FakeOSMScoutClient(), BasemapReloadNotifier()),
            updates = updates
        ).apply { ioDispatcher = mainDispatcherRule.dispatcher }

        updates.checkNow()
        advanceUntilIdle()
        val oldCheckedAt = updates.state.value.lastCheckedAtEpochMs
        serverA.failTextOf = serverA.indexUrl to RepositoryFailure.TransportFailed("offline")
        now += 1_000L
        updates.checkNow()
        advanceUntilIdle()
        assertEquals(
            "the previous source left a report and a failed attempt behind",
            oldCheckedAt,
            updates.state.value.lastCheckedAtEpochMs
        )
        assertEquals(
            RepositoryFailure.TransportFailed("offline"),
            updates.state.value.lastAttemptFailure
        )

        val requestsOnA = serverA.requested.size
        val requestsOnB = serverB.requested.size
        viewModel.refreshSources()
        advanceUntilIdle()
        viewModel.selectSource(repositoryB)
        advanceUntilIdle()
        viewModel.confirmSourceSwitch()
        advanceUntilIdle()

        assertNull("the previous source's failure is cleared", updates.state.value.lastAttemptFailure)
        assertTrue("a fresh check ran against the new source", serverB.requested.size > requestsOnB)
        assertEquals(
            "the previous source's report is replaced by the new check's timestamp",
            now,
            updates.state.value.lastCheckedAtEpochMs
        )
        assertEquals("the old source is not probed again", requestsOnA, serverA.requested.size)
    }

    private suspend fun viewModel(
        activeSource: MapSource,
        fetcher: RepositoryFetcher,
        servers: List<Pair<String, FakeRepositoryServer>>
    ): MapManagerViewModel {
        settings.save(AppSettings().withSelectedMapSource(activeSource))
        settings.ioDispatcher = mainDispatcherRule.dispatcher
        val registry = MapSourceRegistry(settings, provider, fetcher)
        val viewModel = mapManagerViewModelForTest(
            context,
            downloadManager,
            storageManager,
            provider,
            settings,
            registry,
            BasemapReloadNotifier(),
            BasemapRegistrar(FakeOSMScoutClient(), BasemapReloadNotifier())
        )
        viewModel.ioDispatcher = mainDispatcherRule.dispatcher
        viewModel.refreshSources()
        return viewModel
    }

    private fun routingFetcher(vararg servers: Pair<String, FakeRepositoryServer>): RepositoryFetcher =
        object : RepositoryFetcher {
            private fun serverFor(url: String): FakeRepositoryServer =
                servers.first { url.startsWith(it.first) }.second

            override suspend fun text(url: String): TextFetch = serverFor(url).text(url)

            override suspend fun download(
                url: String,
                onBytes: (ByteArray, Int) -> Unit
            ): RepositoryFailure? = serverFor(url).download(url, onBytes)
        }

    private fun installRepositoryMap(directoryName: String, baseUrl: String) {
        val directory: Path = storageManager.mapsRootDir.resolve(directoryName)
        Files.createDirectories(directory)
        Files.write(directory.resolve("types.dat"), "types".toByteArray())
        val document =
            """{"schema":1,"typeConfigVersion":$version,"generatedAt":"2026-09-01T00:00:00Z",""" +
                """"output":{"files":{"map.lib":{"size":10,"crc32":1}}}}"""
        Files.write(directory.resolve("db.json"), document.toByteArray())
        MapSourceMarker.write(directory, MapSourceRecord(MapSourceKind.REPOSITORY, baseUrl, version))
    }
}
