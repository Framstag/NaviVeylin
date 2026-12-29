package com.naviveylin.platform.mapmanager

import android.app.Application
import android.content.Intent
import androidx.test.core.app.ApplicationProvider
import com.framstag.libosmscout.client.BasemapManager
import com.framstag.libosmscout.client.FakeMapDownloadManager
import com.framstag.libosmscout.client.FakeOSMScoutClient
import com.framstag.libosmscout.client.MapDownloadManager
import com.framstag.libosmscout.client.MapProvider
import com.naviveylin.core.diagnostics.EngineTimeSource
import com.naviveylin.core.mapsource.port.BasemapVersion
import com.naviveylin.core.mapsource.port.MapSource
import com.naviveylin.core.mapsource.port.MapSourceKind
import com.naviveylin.core.mapsource.port.RepositoryFailure
import com.naviveylin.core.mapsource.port.RepositoryFetcher
import com.naviveylin.core.mapsource.port.RepositoryUrlPlanner
import com.naviveylin.core.mapsource.port.TextFetch
import com.naviveylin.core.runtime.BasemapReloadNotifier
import com.naviveylin.data.HttpUrlFetcher
import com.naviveylin.mapsource.BasemapRegistrar
import com.naviveylin.mapsource.MapSourceRegistry
import com.naviveylin.mapsource.MapStorageManager
import com.naviveylin.mapsource.MapUpdates
import com.naviveylin.service.MapDownloadService
import com.naviveylin.settings.AppSettings
import com.naviveylin.settings.SettingsStorage
import com.naviveylin.settings.withSelectedMapSource
import com.naviveylin.test.MainDispatcherRule
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import java.nio.file.Files
import java.util.zip.CRC32

/**
 * A download reports progress for every 8 KB chunk it reads. Publishing every chunk to the state flow
 * and starting the foreground service once per chunk is what issue #1797 measured; these cases pin the
 * coalesced behaviour of every progress path.
 */
@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
class DownloadProgressCoalescingTest {

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    private val provider = MapProvider("test", "http://127.0.0.1:1", "http://127.0.0.1:1/list.php")

    private var nowMillis = 1_000L
    private val timeSource = EngineTimeSource { nowMillis }

    @Test
    fun aRepositoryUpdateThrottlesTheServiceNotificationToOnePerSecond() {
        val context = ApplicationProvider.getApplicationContext<Application>()
        val storage = MapStorageManager(context)
        storage.mapsRootDir.toFile().deleteRecursively()
        val settings = SettingsStorage(context)
        val registry = MapSourceRegistry(settings, provider, OfflineRepositoryFetcher())
        val client = FakeOSMScoutClient()
        val notifier = BasemapReloadNotifier()
        val viewModel = mapManagerViewModelForTest(
            application = context,
            downloadManager = FakeMapDownloadManager(installedDirs = { emptyList() }),
            storageManager = storage,
            provider = provider,
            settings = settings,
            registry = registry,
            reloadNotifier = notifier,
            client = client,
            basemapRegistrar = BasemapRegistrar(client, notifier)
        )
        viewModel.timeSource = timeSource
        drain(context)

        // 50 chunks within one second, all still 0 % of a large file.
        repeat(50) { done -> viewModel.publishUpdateProgress("europe-germany-berlin", done.toLong(), 1_000_000L) }

        assertEquals(
            "the foreground service is notified once, not once per chunk",
            1,
            drain(context).size
        )

        nowMillis += 1_000L
        viewModel.publishUpdateProgress("europe-germany-berlin", 50_000L, 1_000_000L)
        assertEquals(
            "the next second notifies again",
            1,
            drain(context).size
        )
    }

    @Test
    fun aProviderDownloadThrottlesTheServiceNotificationToOnePerSecond() {
        val context = ApplicationProvider.getApplicationContext<Application>()
        val mapsDir = Files.createTempDirectory("progress-coalescing-provider")
        val settings = SettingsStorage(context)
        val viewModel = BasemapViewModel(
            context,
            BasemapManager(provider, mapsDir),
            BasemapRegistrar(FakeOSMScoutClient(), BasemapReloadNotifier()),
            MapSourceRegistry(settings, provider, HttpUrlFetcher())
        )
        val listener = viewModel.createDownloadListener()
        viewModel.timeSource = timeSource
        drain(context)

        // 50 chunks within one second, all still 0 % of a large file.
        repeat(50) { bytes -> listener.onProgress("basemap", bytes.toLong(), 1_000_000L) }

        assertEquals(
            "the foreground service is notified once, not once per chunk",
            1,
            drain(context).size
        )

        nowMillis += 1_000L
        listener.onProgress("basemap", 50_000L, 1_000_000L)
        assertEquals(
            "the next second notifies again",
            1,
            drain(context).size
        )
    }

    @Test
    fun aRepositoryBasemapDownloadThrottlesTheServiceNotificationToOnePerSecond() = runTest(
        mainDispatcherRule.dispatcher
    ) {
        val context = ApplicationProvider.getApplicationContext<Application>()
        val mapsDir = Files.createTempDirectory("progress-coalescing-repository")
        val baseUrl = "https://maps.example.org/repo"
        val version = MapDownloadManager.DATABASE_FORMAT_VERSION
        val storage = SettingsStorage(context)
        storage.ioDispatcher = mainDispatcherRule.dispatcher
        storage.save(AppSettings().withSelectedMapSource(MapSource(MapSourceKind.REPOSITORY, baseUrl)))
        val fetcher = ChunkedBasemapRepository(baseUrl, version)
        val viewModel = BasemapViewModel(
            context,
            BasemapManager(provider, mapsDir),
            BasemapRegistrar(FakeOSMScoutClient(), BasemapReloadNotifier()),
            MapSourceRegistry(storage, provider, fetcher)
        )
        viewModel.timeSource = timeSource
        viewModel.ioDispatcher = mainDispatcherRule.dispatcher
        viewModel.refresh()
        advanceUntilIdle()
        drain(context)

        viewModel.downloadRepositoryBasemap(BasemapVersion(version, "2026-09-07T10:00:00Z"))
        advanceUntilIdle()

        assertEquals(
            "the foreground service is notified once, not once per chunk",
            1,
            drain(context).size
        )
    }

    /** The service-update intents started on [context], consuming the recorded queue. */
    private fun drain(context: Application): List<Intent> {
        val shadow = shadowOf(context)
        val updates = mutableListOf<Intent>()
        while (true) {
            val intent = shadow.nextStartedService ?: break
            if (intent.action == MapDownloadService.ACTION_UPDATE) {
                updates.add(intent)
            }
        }
        return updates
    }
}

/**
 * A repository that serves one basemap slot and delivers its data file in 8 KB chunks, the way
 * [HttpUrlFetcher] reads a real download.
 */
private class ChunkedBasemapRepository(
    private val baseUrl: String,
    private val version: Int
) : RepositoryFetcher {

    private val body = ByteArray(64 * 1024) { 3 }
    private val crc = CRC32().apply { update(body, 0, body.size) }.value

    private val manifest =
        """{"schema":1,"versions":[{"typeConfigVersion":$version,"changedAt":"2026-09-07T10:00:00Z"}]}"""
    private val metadata =
        """{"schema":1,"typeConfigVersion":$version,"generatedAt":"2026-09-09T08:00:00Z",""" +
            """"output":{"files":{"water.idx":{"size":${body.size},"crc32":$crc}}}}"""

    override suspend fun text(url: String): TextFetch = when (url) {
        RepositoryUrlPlanner.basemapManifestUrl(baseUrl) -> TextFetch.Loaded(manifest)
        RepositoryUrlPlanner.basemapMetadataUrl(baseUrl, version) -> TextFetch.Loaded(metadata)
        else -> TextFetch.Failed(RepositoryFailure.HttpStatus(404))
    }

    override suspend fun download(
        url: String,
        onBytes: (ByteArray, Int) -> Unit
    ): RepositoryFailure? {
        if (url != RepositoryUrlPlanner.basemapFileUrl(baseUrl, version, "water.idx")) {
            return RepositoryFailure.HttpStatus(404)
        }
        var offset = 0
        while (offset < body.size) {
            val length = minOf(8 * 1024, body.size - offset)
            onBytes(body.copyOfRange(offset, offset + length), length)
            offset += length
        }
        return null
    }
}
