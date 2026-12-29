package com.naviveylin.platform.mapmanager

import com.naviveylin.feature.mapmanager.BasemapAvailability

import android.app.Application
import android.util.Log
import androidx.annotation.VisibleForTesting
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.framstag.libosmscout.client.BasemapManager
import com.framstag.libosmscout.client.MapDownloadListener
import com.naviveylin.R
import com.naviveylin.core.runtime.BasemapReloadNotifier
import com.naviveylin.core.mapsource.port.BasemapAvailability as RepositoryAvailability
import com.naviveylin.core.diagnostics.EngineTimeSource
import com.naviveylin.core.mapsource.BasemapUpdate
import com.naviveylin.core.mapsource.port.BasemapVersion
import com.naviveylin.core.mapsource.port.DatabaseMetadata
import com.naviveylin.core.mapsource.DatabaseMetadataParser
import com.naviveylin.core.mapsource.port.DownloadOutcome
import com.naviveylin.core.mapsource.port.MapSource
import com.naviveylin.core.mapsource.port.MapSourceKind
import com.naviveylin.core.mapsource.MapSourceMarker
import com.naviveylin.core.mapsource.port.MapSourceRecord
import com.naviveylin.mapsource.BasemapAdmission
import com.naviveylin.mapsource.BasemapDataFormat
import com.naviveylin.mapsource.BasemapRegistrar
import com.naviveylin.mapsource.MapSourceRegistry
import com.naviveylin.service.MapDownloadService
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import javax.inject.Inject

/** State for the basemap section in the map manager screen. */
data class BasemapUiState(
    val availability: BasemapAvailability = BasemapAvailability.Unknown,
    val archives: List<BasemapManager.BasemapArchive> = emptyList(),
    /** Newest archive per variant (full/minimal) for display. */
    val variants: List<BasemapManager.BasemapArchive> = emptyList(),
    val installedInfo: BasemapManager.BasemapInfo? = null,
    /**
     * The installed basemap's data format version, when this build cannot read it. The basemap is then not
     * registered with the native client, so the section says why and what fixes it (issue #23).
     */
    val outdatedFormat: BasemapAdmission.Rejected? = null,
    val isDownloading: Boolean = false,
    val progress: Int = 0,
    val updateAvailable: Boolean = false,
    val error: String? = null,
    /**
     * The active map source. A repository source compares the version its availability manifest publishes
     * with the metadata the installed basemap carries, so it reports an update state just as the shipped
     * provider does (spec `basemap-discovery` — "Report basemap version for updates").
     */
    val source: MapSource = MapSource.BuiltInProvider,
    /** The repository's basemap version offered for download, when the active source is a repository. */
    val repositoryVersion: BasemapVersion? = null
) {

    /** True when the active source is a repository rather than the shipped provider. */
    val sourceIsRepository: Boolean
        get() = source.isRepository
}

/**
 * ViewModel for the world basemap: discovery, download/update, delete,
 * and reload of the native basemap database (basemap-loading spec).
 *
 * Which protocol obtains the basemap follows the active source: the shipped provider publishes tar.gz
 * archives, a repository publishes a version slot (spec `basemap-download` — "A tar.gz archive is not
 * used by a repository source").
 */
@HiltViewModel
class BasemapViewModel @Inject constructor(
    private val application: Application,
    private val basemapManager: BasemapManager,
    private val basemapRegistrar: BasemapRegistrar,
    private val sourceRegistry: MapSourceRegistry
) : ViewModel() {

    private val _uiState = MutableStateFlow(BasemapUiState())
    val uiState: StateFlow<BasemapUiState> = _uiState.asStateFlow()

    /** The clock the progress throttle reads, so a test moves time instead of waiting for it. */
    internal var timeSource: EngineTimeSource = EngineTimeSource.System

    /** Shared coalescing of UI-state progress and foreground-service updates (issue #1797). */
    private val progressThrottle = ProgressPublishThrottle(EngineTimeSource { timeSource.nowMillis() })

    /**
     * Dispatcher every probe, download and delete runs on. A test may replace it, so a probe can be
     * driven step by step rather than raced against real IO (the seam `SettingsStorage` uses).
     */
    internal var ioDispatcher: CoroutineDispatcher = Dispatchers.IO

    /**
     * Dispatcher every UI-state change is published on. The section renders [uiState] while it composes,
     * so a value written from a probe, a download callback or the native download listener's own thread
     * applies a snapshot on that thread and the recomposition it triggers touches the view hierarchy from
     * there (`Only the original thread that created a view hierarchy can touch its views`, issue #1024).
     * A test may replace it, as with [ioDispatcher].
     */
    internal var mainDispatcher: CoroutineDispatcher = Dispatchers.Main.immediate

    /** Publish one UI-state change on the main dispatcher, from a coroutine on any dispatcher. */
    private suspend fun publish(transform: (BasemapUiState) -> BasemapUiState) {
        withContext(mainDispatcher) { _uiState.value = transform(_uiState.value) }
    }

    /** The same publish for a callback that is not a coroutine (the native download listener). */
    private fun publishFromCallback(transform: (BasemapUiState) -> BasemapUiState) {
        viewModelScope.launch(mainDispatcher) { _uiState.value = transform(_uiState.value) }
    }

    private var downloadHandle: String? = null

    /** The probe whose result may still arrive; a new probe or a source change retires it. */
    private var probeJob: Job? = null

    /** Set while a repository basemap install runs, so its cancel action is honoured. */
    @Volatile
    private var repositoryInstallCancelled = false

    init {
        refresh()
    }

    /**
     * Probe the active source + read installed state.
     *
     * A result from a source that is no longer active is dropped instead of published, so a switch
     * never shows the previous source's basemap state (spec `basemap-discovery` — "Probe follows the
     * source, not the stale one").
     */
    fun refresh() {
        probeJob?.cancel()
        probeJob = viewModelScope.launch(ioDispatcher) {
            val source = sourceRegistry.activeSource()
            val installed = basemapManager.getInstalledBasemapInfo()

            if (source.isRepository) {
                refreshFromRepository(source, installed)
                return@launch
            }

            val archives = basemapManager.fetchAvailableBasemaps()
            val updateAvailable = installed != null && basemapManager.isUpdateAvailable()
            val variants = newestPerVariant(archives)
            val outdated = outdatedFormat()
            if (registryHasMovedOn(source)) return@launch
            val probed = BasemapUiState(
                availability = if (archives.isEmpty()) {
                    BasemapAvailability.Unavailable
                } else {
                    BasemapAvailability.Available
                },
                archives = archives,
                variants = variants,
                installedInfo = installed,
                outdatedFormat = outdated,
                updateAvailable = updateAvailable,
                source = source
            )
            publish { probed }
        }
    }

    /** Read the repository's basemap manifest; a missing one is "unavailable", never an error. */
    private suspend fun refreshFromRepository(
        source: MapSource,
        installed: BasemapManager.BasemapInfo?
    ) {
        val availability = sourceRegistry.repositoryBasemap(source).availableVersion()
        if (registryHasMovedOn(source)) return
        val offered = (availability as? RepositoryAvailability.Available)?.version
        // The comparison base is the installed slot's own metadata; a basemap that is not installed yet has
        // nothing to compare, so it reports no update (spec `basemap-discovery` — "No basemap installed").
        val installedMetadata = if (installed != null) installedBasemapMetadata() else null
        val outdated = outdatedFormat()
        val probed = BasemapUiState(
            availability = when (availability) {
                is RepositoryAvailability.Available -> BasemapAvailability.Available
                RepositoryAvailability.Unavailable, is RepositoryAvailability.Failed ->
                    BasemapAvailability.Unavailable
            },
            installedInfo = installed,
            outdatedFormat = outdated,
            updateAvailable = offered != null && installedMetadata != null &&
                BasemapUpdate.isNewer(offered, installedMetadata),
            source = source,
            repositoryVersion = offered
        )
        publish { probed }
    }

    /**
     * The installed basemap's data format version when this build cannot read it, else null.
     *
     * The same decision the startup path and the registrar take ([BasemapDataFormat]), so the section never
     * claims a basemap is in use that the native client refuses to open (issue #23).
     */
    private fun outdatedFormat(): BasemapAdmission.Rejected? =
        BasemapDataFormat.admit(
            basemapManager.getBasemapDirectory(),
            sourceRegistry.databaseFormatVersion
        ) as? BasemapAdmission.Rejected

    /**
     * The metadata the installed basemap carries, or null when none is installed or it is unreadable.
     *
     * This is the comparison base for the repository source: the manifest publishes a version and a change
     * time, and the installed slot's own metadata says what was installed (spec `basemap-discovery` —
     * "Report basemap version for updates").
     */
    private fun installedBasemapMetadata(): DatabaseMetadata? =
        DatabaseMetadataParser.readInstalled(basemapManager.getBasemapDirectory())

    /** True when the active source changed after [source] was read, so its result must be dropped. */
    private suspend fun registryHasMovedOn(source: MapSource): Boolean =
        !mayPublish(source)

    /**
     * Whether a probe result for [source] may be published: only when that source is still the active
     * one, so a switch never shows the previous source's basemap state (spec `basemap-discovery` —
     * "Probe follows the source, not the stale one").
     */
    @VisibleForTesting
    internal suspend fun mayPublish(source: MapSource): Boolean =
        sourceRegistry.activeSource() == source

    /** The newest archive per variant (full/minimal), so the UI never lists historical builds. */
    private fun newestPerVariant(
        archives: List<BasemapManager.BasemapArchive>
    ): List<BasemapManager.BasemapArchive> =
        archives.groupBy { it.isMinimal }
            .values
            .map { it.first() }
            .sortedBy { it.isMinimal } // full first, then minimal

    /** Download (or update to) the given archive from the shipped provider. */
    fun download(archive: BasemapManager.BasemapArchive) {
        if (_uiState.value.isDownloading) return
        Log.d(TAG, "download: ${archive.fileName}")
        _uiState.value = _uiState.value.copy(isDownloading = true)
        MapDownloadService.start(application)
        downloadHandle = basemapManager.downloadBasemap(archive, createDownloadListener())
    }

    /**
     * Install the repository's published basemap version: same verified-download path as a regional
     * database, and the installed slot replaces an existing basemap only when it is complete.
     */
    fun downloadRepositoryBasemap(version: BasemapVersion) {
        if (_uiState.value.isDownloading) return
        val source = _uiState.value.source
        if (!source.isRepository) return
        Log.d(TAG, "download repository basemap version=${version.typeConfigVersion}")
        repositoryInstallCancelled = false
        _uiState.value = _uiState.value.copy(isDownloading = true, progress = 0)
        MapDownloadService.start(application)
        val basemapDirectory = basemapManager.getBasemapDirectory()
        viewModelScope.launch(ioDispatcher) {
            val outcome = sourceRegistry.repositoryBasemap(source).install(
                version = version,
                basemapDirectory = basemapDirectory,
                isCancelled = { repositoryInstallCancelled },
                onProgress = { done, total ->
                    val pct = if (total > 0L) ((done * 100) / total).toInt().coerceIn(0, 99) else 0
                    if (progressThrottle.shouldPublishState("basemap", pct)) {
                        publishFromCallback { it.copy(progress = pct) }
                    }
                    if (progressThrottle.shouldUpdateService()) {
                        MapDownloadService.update(application, 1)
                    }
                }
            )
            MapDownloadService.stop(application)
            when (outcome) {
                DownloadOutcome.Completed -> {
                    // Record the installing source in the basemap directory, so a later switch knows
                    // whose data this is (spec `map-source-selection` — "Installed map data records
                    // the source it came from").
                    if (!MapSourceMarker.write(
                            basemapDirectory,
                            MapSourceRecord(
                                sourceKind = MapSourceKind.REPOSITORY,
                                baseUrl = source.baseUrl,
                                databaseVersion = version.typeConfigVersion
                            )
                        )
                    ) {
                        Log.w(TAG, "could not record the basemap's source in $basemapDirectory")
                    }
                    publish { it.copy(isDownloading = false, progress = 100) }
                    applyBasemapChange(basemapDirectory.toString())
                    refresh()
                }
                DownloadOutcome.Cancelled -> {
                    publish { it.copy(isDownloading = false, progress = 0) }
                    refresh()
                }
                is DownloadOutcome.Failed -> {
                    publish {
                        it.copy(
                            isDownloading = false,
                            progress = 0,
                            error = failureMessage(outcome)
                        )
                    }
                    refresh()
                }
            }
        }
    }

    /**
     * The download listener driving UI state and the native reload. Extracted
     * so the [onComplete] path is unit-testable without running a real
     * download (which starts a Hilt foreground service + native build).
     */
    @VisibleForTesting
    internal fun createDownloadListener(): MapDownloadListener =
        object : MapDownloadListener {
            override fun onProgress(m: String, bytes: Long, total: Long) {
                val pct = if (total > 0L) ((bytes * 100) / total).toInt().coerceIn(0, 99) else 0
                if (progressThrottle.shouldPublishState("basemap", pct)) {
                    publishFromCallback { it.copy(progress = pct) }
                }
                if (progressThrottle.shouldUpdateService()) {
                    MapDownloadService.update(application, 1)
                }
            }

            override fun onComplete(m: String, dir: String) {
                Log.d(TAG, "onComplete: $dir")
                downloadHandle = null
                publishFromCallback { it.copy(isDownloading = false, progress = 100) }
                MapDownloadService.stop(application)
                // The shipped provider installed this basemap; record that, so a source switch can
                // tell whose data it is (design D4). A marker that cannot be written does not fail
                // the install; the reader then attributes the directory to the built-in provider.
                if (!MapSourceMarker.write(
                        java.nio.file.Paths.get(dir),
                        MapSourceRecord(
                            sourceKind = MapSourceKind.BUILT_IN_PROVIDER,
                            baseUrl = null,
                            databaseVersion = sourceRegistry.databaseFormatVersion
                        )
                    )
                ) {
                    Log.w(TAG, "could not record the basemap's source in $dir")
                }
                // Register the installed directory for the running session and
                // reload, so the basemap shows without an app restart
                // (spec: basemap-loading — first-time installation + re-render).
                applyBasemapChange(dir)
                refresh()
            }

            override fun onError(m: String, msg: String) {
                Log.e(TAG, "onError: $msg")
                downloadHandle = null
                MapDownloadService.stop(application)
                refresh()
            }
        }

    /**
     * Register a changed basemap directory for the running session, reload
     * the native basemap database, and notify renderers to re-render
     * (spec: basemap-loading — download/update/delete while the app runs).
     * An empty [dir] unloads the basemap.
     */
    @VisibleForTesting
    internal fun applyBasemapChange(dir: String) {
        basemapRegistrar.apply(dir)
    }

    /**
     * Update the installed basemap from the active source: a repository source installs its published
     * version slot; the shipped provider downloads its newest archive.
     */
    fun update() {
        val state = _uiState.value
        if (state.sourceIsRepository) {
            val version = state.repositoryVersion ?: return
            downloadRepositoryBasemap(version)
            return
        }
        val latest = state.variants.firstOrNull() ?: return
        download(latest)
    }

    fun cancel() {
        downloadHandle?.let { basemapManager.cancelDownload(it) }
        downloadHandle = null
        repositoryInstallCancelled = true
    }

    /** Delete the installed basemap. */
    fun delete() {
        viewModelScope.launch(ioDispatcher) {
            val deleted = basemapManager.deleteBasemap()
            if (deleted) {
                // Unload the basemap for the running session and re-render
                // (spec: basemap-loading — delete while running; basemap-ui —
                // "Basemap status clears when its source's data is deleted").
                applyBasemapChange("")
                refresh()
            } else {
                publish {
                    it.copy(error = application.getString(R.string.basemap_delete_failed))
                }
            }
        }
    }

    /** Dismiss the error message. */
    fun dismissError() {
        _uiState.value = _uiState.value.copy(error = null)
    }

    /** A message a user can act on: which file failed, or that the source did not answer. */
    private fun failureMessage(outcome: DownloadOutcome.Failed): String =
        when (val failure = outcome.failure) {
            is com.naviveylin.core.mapsource.port.RepositoryFailure.VerificationFailed ->
                "Download of ${failure.fileName} did not match the server's checksum"
            is com.naviveylin.core.mapsource.port.RepositoryFailure.DatabaseNotPublished ->
                "The source does not publish this basemap version for this app"
            else -> "Basemap download failed: ${failure.javaClass.simpleName}"
        }

    private companion object {
        private const val TAG = "BasemapVM"
    }
}
