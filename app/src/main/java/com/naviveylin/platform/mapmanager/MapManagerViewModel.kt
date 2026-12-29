package com.naviveylin.platform.mapmanager

import com.naviveylin.feature.mapmanager.DownloadState
import com.naviveylin.feature.mapmanager.MapEntryState
import com.naviveylin.feature.mapmanager.UpdateTransferState

import android.app.Application
import android.util.Log
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.framstag.libosmscout.client.AvailableMapEntry
import com.framstag.libosmscout.client.BasemapManager
import com.framstag.libosmscout.client.MapDownloadListener
import com.naviveylin.core.mapsource.port.BasemapAvailability as RepositoryAvailability
import com.naviveylin.core.diagnostics.EngineTimeSource
import com.framstag.libosmscout.client.MapDownloadManager
import com.framstag.libosmscout.client.MapProvider
import com.naviveylin.core.runtime.BasemapReloadNotifier
import com.naviveylin.core.mapsource.port.DatabaseMetadata
import com.naviveylin.core.mapsource.port.DatabaseMetadataResult
import com.naviveylin.core.mapsource.DatabaseMetadataParser
import com.naviveylin.core.mapsource.DeclaredTypes
import com.naviveylin.core.mapsource.port.DownloadOutcome
import com.naviveylin.core.mapsource.port.IndexRegion
import com.naviveylin.core.mapsource.port.InstalledTypeVerdict
import com.naviveylin.core.mapsource.port.MapSource
import com.naviveylin.core.mapsource.port.MapSourceKind
import com.naviveylin.core.mapsource.MapSourceMarker
import com.naviveylin.core.mapsource.port.MapSourceRecord
import com.naviveylin.core.mapsource.MapTreeDiscovery
import com.naviveylin.core.mapsource.port.MapUpdateItem
import com.naviveylin.core.mapsource.port.MapUpdateKind
import com.naviveylin.core.mapsource.port.RegionIndexResult
import com.naviveylin.core.mapsource.port.RepositoryFailure
import com.naviveylin.core.mapsource.port.RepositoryDownloadPlanResult
import com.naviveylin.core.mapsource.port.RepositoryUrlPlanner
import com.naviveylin.core.mapsource.StaleInstallCheck
import com.naviveylin.data.AssetCopier
import com.naviveylin.mapsource.BasemapRegistrar
import com.naviveylin.mapsource.MapDataRegistrar
import com.naviveylin.mapsource.MapSourceRegistry
import com.naviveylin.mapsource.MapSourceSwitchPlan
import com.naviveylin.mapsource.MapSourceSwitchUseCase
import com.naviveylin.mapsource.MapSourceSwitcher
import com.naviveylin.mapsource.MapStorageManager
import com.naviveylin.settings.SettingsStorage
import com.naviveylin.mapsource.MapUpdates
import com.naviveylin.mapsource.MapUpdatesState
import com.naviveylin.settings.selectedMapSource
import com.naviveylin.settings.withSelectedMapSource
import com.naviveylin.R
import com.naviveylin.service.MapDownloadService
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import java.nio.file.Files
import java.nio.file.Path
import java.nio.file.Paths
import javax.inject.Inject


@HiltViewModel
class MapManagerViewModel @Inject constructor(
    internal val application: Application,
    private val downloadManager: MapDownloadManager,
    internal val storageManager: MapStorageManager,
    private val defaultProvider: MapProvider,
    private val settingsStorage: SettingsStorage,
    internal val sourceRegistry: MapSourceRegistry,
    private val basemapReloadNotifier: BasemapReloadNotifier,
    internal val basemapRegistrar: BasemapRegistrar,
    internal val basemapManager: BasemapManager,
    internal val mapUpdates: MapUpdates,
    internal val mapDataRegistrar: MapDataRegistrar,
    private val assetCopier: AssetCopier
) : ViewModel() {

    /** Plans and performs a source switch (spec `map-source-selection`). */
    private val switcher = MapSourceSwitcher(storageManager.mapsRootDir)

    /**
     * The update check is process-scoped and this screen only reads its result, so the screen collects the
     * check's own state instead of the view model mirroring it: a copy taken here would lag the check by as
     * long as its collector waits, and the surface would show a state the check has already replaced
     * (spec `map-updates` — "The check result survives a restart").
     */
    val updates: StateFlow<MapUpdatesState> = mapUpdates.state

    internal val _uiState = MutableStateFlow(MapManagerUiState())
    val uiState: StateFlow<MapManagerUiState> = _uiState.asStateFlow()

    /**
     * Dispatcher every fetch, delete and source switch runs on. A test may replace it, so the work is
     * driven step by step instead of raced against real thread pools (the seam `SettingsStorage` uses).
     */
    internal var ioDispatcher: CoroutineDispatcher = Dispatchers.IO

    /** The clock the progress throttle reads, so a test moves time instead of waiting for it. */
    internal var timeSource: EngineTimeSource = EngineTimeSource.System

    /** Shared coalescing of UI-state progress and foreground-service updates (issue #1797). */
    internal val progressThrottle = ProgressPublishThrottle(EngineTimeSource { timeSource.nowMillis() })

    /** Map from map name to active download state. */
    private val downloadStates = mutableMapOf<String, MapEntryState>()

    /** Repository downloads the user cancelled, by map name; polled by the running install. */
    private val cancelledRepositoryDownloads = mutableSetOf<String>()

    /** The update transfers of this screen, keyed by the installation's directory name. */
    internal val updateTransfers = mutableMapOf<String, UpdateTransferState>()

    /** Updates the user cancelled, by installation directory name; polled by the running transfer. */
    internal val cancelledUpdates = mutableSetOf<String>()

    /** True while the update queue runs, so the download service is held for the whole queue. */
    @Volatile
    internal var isUpdating = false

    /** Serialises the update queue: one transfer at a time, whichever action asked for it. */
    internal val updateQueueMutex = Mutex()

    init {
        refreshInstalledMaps()
    }


    fun refreshAvailableMaps() {
        viewModelScope.launch(ioDispatcher) {
            _uiState.update { it.copy(isLoading = true, error = null) }
            try {
                val entries = downloadManager.fetchAvailableMaps(defaultProvider)
                _uiState.update {
                    it.copy(
                        availableEntries = entries,
                        isLoading = false
                    )
                }
                // Merge installed maps after fetch
                refreshInstalledMaps()
            } catch (e: Exception) {
                _uiState.update {
                    it.copy(
                        isLoading = false,
                        error = e.message ?: "Failed to fetch map list"
                    )
                }
            }
        }
    }

    /**
     * Delete one installed map directory, finishing what the native delete leaves behind.
     *
     * `MapDirectory::DeleteDatabase()` removes the files in its own lists and then needs the directory to be
     * empty (`MapDirectory.cpp:144-174`). A repository installation always holds files those lists do not
     * know — the app's `db.json` ([DatabaseMetadataParser.METADATA_FILE_NAME]) and `.source.json`
     * ([MapSourceMarker.FILE_NAME]), and the mapgen slot's `ptroutes.dat` — so the native call reports
     * failure and leaves an invalid directory behind that the app can neither use nor download again
     * (issue #119). The app therefore removes the directory tree itself, the way the basemap's delete
     * already does, and asks the map manager once more: on an absent directory `DeleteDatabase()` succeeds
     * (`RemoveFile` treats a missing file as removed, `File.cpp:42-52`), which is what drops the map
     * manager's registration (spec `map-download-infrastructure` — "Delete removes map manager
     * registration").
     *
     * Only a directory inside the maps root is swept: a path outside it is not this app's to remove
     * recursively, so a native failure there stays a failure.
     *
     * @return whether the directory is gone; an already absent directory counts as deleted
     */
    private fun deleteMapDirectory(path: String): Boolean {
        if (downloadManager.deleteMap(path)) {
            return true
        }

        val directory = Paths.get(path)
        removeDirectoryTree(directory)
        if (!Files.exists(directory)) {
            downloadManager.deleteMap(path)
            return true
        }
        return false
    }

    /**
     * Remove [directory] and everything below it, when it lies inside the maps root.
     *
     * @return whether the directory is gone afterwards
     */
    private fun removeDirectoryTree(directory: Path): Boolean {
        val root = storageManager.mapsRootDir.toAbsolutePath().normalize()
        if (!directory.toAbsolutePath().normalize().startsWith(root) || !Files.isDirectory(directory)) {
            return !Files.exists(directory)
        }
        Files.walk(directory).use { paths ->
            paths.sorted(Comparator.reverseOrder()).forEach { runCatching { Files.deleteIfExists(it) } }
        }
        return !Files.exists(directory)
    }

    fun refreshInstalledMaps() {
        viewModelScope.launch(ioDispatcher) {
            try {
                // The native scan reports every directory holding a `types.dat`, and a swap whose cleanup
                // failed leaves the previous installation in `.<name>.backup` beside its target — staging
                // data, not a map to list or to offer a delete for (spec `map-updates` — "Data left by an
                // interrupted update is recognised, not mistaken for a map").
                // The basemap directory is an overlay registered by BasemapSection, not a regional
                // installation: the native scan reports every directory holding a `types.dat`, so it
                // would otherwise be listed, judged against the regional stylesheet and offered the
                // regional download/delete actions (spec `map-updates` — "The basemap overlay is not
                // listed as an installed map").
                val dirs = MapTreeDiscovery.installedOnly(downloadManager.installedMaps)
                    .filterNot { isBasemapDirectory(Paths.get(it)) }
                val pathSet = dirs.toSet()

                // The declared type set the app ships, compared with what each installation carries:
                // a database short of declared names predates the stylesheet, whatever its metadata
                // says (spec `map-updates`). Both reads are file reads on this dispatcher, and the
                // answer is computed here rather than stored (design D2 of
                // `report-a-stale-map-install`).
                val declaredTypes = DeclaredTypes.readDeclaredNames(
                    assetCopier.stylesheetsDirectory().toPath()
                        .resolve(DeclaredTypes.DECLARED_FILE_NAME)
                )
                val typeShortfalls = dirs.mapNotNull { dir ->
                    val verdict = StaleInstallCheck.of(
                        Paths.get(dir),
                        declaredTypes,
                        MapDownloadManager.DATABASE_FORMAT_VERSION
                    )
                    (verdict as? InstalledTypeVerdict.Missing)?.let { missing -> dir to missing.count }
                }.toMap()

                // Build synthetic entries for installed maps, preferring existing entry names for proper casing
                val currentEntries = _uiState.value.availableEntries
                val currentByName = currentEntries.groupBy { it.name.lowercase() }

                val synthetic = dirs.mapNotNull { dir ->
                    try {
                        val dirName = java.nio.file.Paths.get(dir).fileName.toString()
                        // Use existing entry name if available (preserves provider casing)
                        val existing = currentByName[dirName]
                        if (existing != null) {
                            existing.first()
                        } else {
                            AvailableMapEntry(dirName, emptyList(), "Installed map",
                                defaultProvider, 0L, "", 0L, -1)
                        }
                    } catch (_: Exception) { null }
                }

                // Merge: synthetic entries replace provider entries with same name (case-insensitive)
                val nonInstalled = currentEntries.filter { entry ->
                    val targetDir = storageManager.targetDirForMap(entry.name)
                    targetDir.toString() !in pathSet && !isBasemapDirectory(targetDir)
                }
                val merged = (synthetic + nonInstalled).distinctBy { it.name.lowercase() }

                _uiState.update {
                    it.copy(
                        installedMapPaths = pathSet,
                        installedSources = dirs.associateWith { dir ->
                            provenanceOf(dir)
                        },
                        installedTypeShortfalls = typeShortfalls,
                        availableEntries = merged
                    )
                }
            } catch (e: Exception) {
                _uiState.update {
                    it.copy(
                        error = application.getString(
                            R.string.map_refresh_failed,
                            e.message ?: application.getString(R.string.unknown_error)
                        )
                    )
                }
            }
        }
    }

    /** Whether [directory] is the basemap directory (or below it), which only the basemap section manages. */
    private fun isBasemapDirectory(directory: Path): Boolean {
        val basemap = storageManager.mapsRootDir
            .resolve(RepositoryUrlPlanner.BASEMAP_DIRECTORY_NAME)
            .toAbsolutePath()
            .normalize()
        val candidate = directory.toAbsolutePath().normalize()
        return candidate == basemap || candidate.startsWith(basemap)
    }

    /** The basemap directory to register after a switch: the installed one, or blank to unload it. */
    private fun survivingBasemapDirectory(): String {
        val basemapDirectory = storageManager.mapsRootDir.resolve(
            com.naviveylin.core.mapsource.port.RepositoryUrlPlanner.BASEMAP_DIRECTORY_NAME
        )
        return if (java.nio.file.Files.isDirectory(basemapDirectory)) basemapDirectory.toString() else ""
    }

    /**
     * Download a repository database: read its metadata, fetch and verify exactly the files it names,
     * register the directory, and record which source installed it.
     *
     * The directory is named after the index identifier path, never the localized display name (spec
     * `map-repository-source` — "A repository database's directory name comes from the index, not the
     * display name"). Progress, cancellation and the foreground service are the same as for a provider
     * download (spec `map-download-infrastructure` — "Repository downloads join the download
     * lifecycle").
     */
    private fun downloadRepositoryMap(entry: AvailableMapEntry) {
        val source = _uiState.value.activeSource
        val idPath = entry.serverDirectory.orEmpty().split("/").filter { it.isNotBlank() }
        if (idPath.isEmpty()) return
        val mapName = entry.name
        val targetDir = storageManager.mapsRootDir.resolve(
            RepositoryUrlPlanner.databaseDirectoryName(idPath)
        )
        if (isBasemapDirectory(targetDir)) return

        cancelledRepositoryDownloads.remove(mapName)
        downloadStates[mapName] = MapEntryState(
            entry = entry,
            downloadState = DownloadState.Downloading,
            progress = 0,
            statusText = ""
        )
        updateActiveDownloads()
        MapDownloadService.start(application)

        viewModelScope.launch(ioDispatcher) {
            val version = sourceRegistry.databaseFormatVersion
            when (
                val planned = sourceRegistry.repositoryLister(source).planDownload(idPath, version)
            ) {
                is RepositoryDownloadPlanResult.Refused -> failRepositoryDownload(mapName, planned.failure)
                is RepositoryDownloadPlanResult.Planned -> {
                    val outcome = sourceRegistry.databaseDownloader().download(
                        plan = planned.plan,
                        metadataDocument = planned.metadataDocument,
                        targetDirectory = targetDir,
                        isCancelled = { mapName in cancelledRepositoryDownloads },
                        onProgress = { done, total ->
                            publishProgress(mapName, done, total)
                        }
                    )
                    when (outcome) {
                        DownloadOutcome.Completed -> {
                            MapSourceMarker.write(
                                targetDir,
                                MapSourceRecord(
                                    sourceKind = MapSourceKind.REPOSITORY,
                                    baseUrl = source.baseUrl,
                                    databaseVersion = version
                                )
                            )
                            downloadManager.registerMapDirectory(targetDir.toString())
                            publishComplete(mapName, targetDir.toString())
                        }
                        DownloadOutcome.Cancelled -> publishError(mapName, DOWNLOAD_CANCELLED)
                        is DownloadOutcome.Failed -> failRepositoryDownload(mapName, outcome.failure)
                    }
                }
            }
        }
    }

    /** Publish a failed repository download: the entry keeps its error until the user dismisses it. */
    private fun failRepositoryDownload(mapName: String, failure: RepositoryFailure) {
        val message = when (failure) {
            is RepositoryFailure.VerificationFailed ->
                application.getString(R.string.map_download_checksum_failed, failure.fileName)
            RepositoryFailure.DatabaseNotPublished ->
                application.getString(R.string.map_download_not_published)
            is RepositoryFailure.HttpStatus ->
                application.getString(R.string.map_download_http_failed, failure.status)
            else -> application.getString(R.string.map_download_failed)
        }
        publishError(mapName, message)
    }

    fun downloadMap(entry: AvailableMapEntry) {
        val mapName = entry.name
        if (isBasemapDirectory(storageManager.targetDirForMap(mapName))) return
        if (_uiState.value.activeSource.isRepository && entry.serverDirectory != null) {
            downloadRepositoryMap(entry)
            return
        }
        Log.d(TAG, "downloadMap: $mapName")
        val targetDir = storageManager.targetDirForMap(mapName)
        Log.d(TAG, "targetDir: $targetDir")

        val entryState = MapEntryState(
            entry = entry,
            downloadState = DownloadState.Downloading,
            progress = 0,
            statusText = application.getString(R.string.download_status_starting),
            downloadHandle = null
        )
        downloadStates[mapName] = entryState
        updateActiveDownloads()

        // Start foreground service on first download
        if (downloadStates.values.any { it.downloadState == DownloadState.Downloading }) {
            MapDownloadService.start(application)
        }

        val handle = downloadManager.downloadMap(entry, targetDir,
            object : MapDownloadListener {
                private var lastLogTime = 0L

                override fun onProgress(m: String, bytes: Long, total: Long) {
                    val now = System.currentTimeMillis()
                    if (now - lastLogTime > 2000) {
                        Log.d(TAG, "onProgress: $m $bytes/$total")
                        lastLogTime = now
                    }
                    publishProgress(m, bytes, total)
                }

                override fun onComplete(m: String, dir: String) {
                    publishComplete(m, dir)
                }

                override fun onError(m: String, msg: String) {
                    publishError(m, msg)
                }
            })

        Log.d(TAG, "download handle: $handle")
        downloadStates[mapName]?.let { existing ->
            downloadStates[mapName] = existing.copy(downloadHandle = handle)
        }
        updateActiveDownloads()
    }

    /**
     * Report download progress for [mapName].
     *
     * Shared by the provider path (through its listener) and the repository path, so a repository
     * download shows the same inline progress as a provider download.
     */
    private fun publishProgress(mapName: String, bytes: Long, total: Long) {
        val pct = if (total > 0) {
            val raw = (bytes * 100 / total).toInt()
            if (raw >= 100) 99 else raw
        } else 0
        if (progressThrottle.shouldPublishState(mapName, pct)) {
            val existing = downloadStates[mapName] ?: return
            downloadStates[mapName] = existing.copy(
                downloadState = DownloadState.Downloading,
                progress = pct,
                statusText = if (total > 0) "$pct%" else "$bytes bytes"
            )
            // Update progress map directly in UI state for reactive updates
            _uiState.update {
                it.copy(progressMap = it.progressMap + (mapName to pct))
            }
        }
        updateActiveDownloads()
    }

    /** Report a finished download for [mapName] and refresh the installed list. */
    private fun publishComplete(mapName: String, dir: String) {
        Log.d(TAG, "onComplete: $mapName at $dir")
        downloadStates.remove(mapName)
        _uiState.update {
            it.copy(progressMap = it.progressMap - mapName)
        }
        updateActiveDownloads()
        refreshInstalledMaps()
    }

    /** Report a failed or cancelled download for [mapName]; the error stays until dismissed. */
    private fun publishError(mapName: String, msg: String) {
        Log.e(TAG, "onError: $mapName - $msg")
        val existing = downloadStates[mapName]
        if (existing != null) {
            val isCancelled = msg == DOWNLOAD_CANCELLED
            downloadStates[mapName] = existing.copy(
                downloadState = if (isCancelled) DownloadState.Available else DownloadState.Error,
                progress = 0,
                statusText = if (isCancelled) {
                    application.getString(R.string.download_status_cancelled)
                } else {
                    application.getString(R.string.download_status_error, msg)
                },
                downloadHandle = null
            )
            if (isCancelled) downloadStates.remove(mapName)
            _uiState.update {
                it.copy(progressMap = it.progressMap - mapName)
            }
            updateActiveDownloads()
        }
    }

    fun cancelDownload(mapName: String) {
        // A repository download has no manager handle; it observes this flag instead.
        cancelledRepositoryDownloads.add(mapName)
        val state = downloadStates[mapName]
        state?.downloadHandle?.let { handle ->
            downloadManager.cancelDownload(handle)
        }
        publishError(mapName, DOWNLOAD_CANCELLED)
    }

    fun deleteMap(mapName: String) {
        val path = storageManager.targetDirPath(mapName)
        if (isBasemapDirectory(Paths.get(path))) return
        viewModelScope.launch(ioDispatcher) {
            try {
                val deleted = deleteMapDirectory(path)
                if (deleted) {
                    refreshInstalledMaps()
                } else {
                    _uiState.update {
                        it.copy(
                            error = application.getString(R.string.map_delete_failed, mapName)
                        )
                    }
                }
            } catch (e: Exception) {
                _uiState.update {
                    it.copy(
                        error = application.getString(
                            R.string.map_delete_failed,
                            e.message ?: application.getString(R.string.unknown_error)
                        )
                    )
                }
            }
        }
    }

    /** Dismiss a download error task; the entry returns to the available state. */
    fun dismissError(mapName: String) {
        downloadStates.remove(mapName)
        _uiState.update {
            it.copy(progressMap = it.progressMap - mapName)
        }
        updateActiveDownloads()
    }

    fun isMapInstalled(entry: AvailableMapEntry): Boolean {
        val targetPath = storageManager.targetDirForMap(entry.name).toString()
        return targetPath in _uiState.value.installedMapPaths
    }

    /**
     * Which source installed [mapName]'s directory, for the installed row's label.
     *
     * @return the marker's record, or the built-in provider when the directory carries no marker (a
     *         map installed before this change) or an unreadable one
     */
    fun installedMapSource(mapName: String): MapSourceRecord =
        provenanceOf(storageManager.targetDirForMap(mapName).toString())

    /** Read a directory's source marker; a path that cannot be read counts as the built-in provider. */
    private fun provenanceOf(directory: String): MapSourceRecord =
        runCatching { MapSourceMarker.sourceOf(Paths.get(directory)) }
            .getOrElse { MapSourceRecord.BuiltInProvider }

    /**
     * The name of the source an installed map came from, for the row's label: the repository's base
     * URL, or the shipped provider's name.
     */
    fun installedMapSourceName(mapName: String): String {
        val source = installedMapSource(mapName).toSource()
        return if (source.isRepository) source.baseUrl else defaultProvider.name
    }

    fun isMapDownloading(entry: AvailableMapEntry): Boolean {
        return entry.name in _uiState.value.downloadingNames
    }

    fun getDownloadState(entry: AvailableMapEntry): MapEntryState? {
        return downloadStates[entry.name]
    }

    /** Get the filesystem path for an installed map. */
    fun getMapPath(mapName: String): String = storageManager.targetDirPath(mapName)

    private fun updateActiveDownloads() {
        val active = downloadStates.values
            .filter {
                it.downloadState == DownloadState.Downloading ||
                    it.downloadState == DownloadState.Error
            }
            .sortedBy { it.entry.name }
        _uiState.update {
            it.copy(
                activeDownloads = active,
                downloadingNames = downloadStates.keys.toSet()
            )
        }
        // Throttle the notification updates to avoid spam; stopping is not throttled, so the service
        // never lingers after the last download ended (spec `map-download-infrastructure` — "The
        // foreground service stops when downloads end").
        if (active.isNotEmpty()) {
            if (!progressThrottle.shouldUpdateService()) return
            MapDownloadService.update(application, active.size)
        } else {
            MapDownloadService.stop(application)
        }
    }

    // ── Map source selection (spec `map-source-selection`, `map-repository-source`) ──────────

    /**
     * Read the offered sources, the active one and the stored URL.
     *
     * Called when the screen opens, so a selection made earlier is visible without a refresh.
     */
    fun refreshSources() {
        viewModelScope.launch(ioDispatcher) {
            val settings = settingsStorage.load()
            _uiState.update {
                it.copy(
                    sources = sourceRegistry.availableSources(),
                    activeSource = settings.selectedMapSource(),
                    repositoryUrlDraft = settings.mapRepositoryUrl
                )
            }
        }
    }

    /**
     * Record the URL the user typed, so it is remembered per source and a later switch back does not
     * issue a request (spec `map-download-ui` — "URL field remembers the last value per source").
     */
    fun updateRepositoryUrlDraft(url: String) {
        _uiState.update {
            it.copy(
                repositoryUrlDraft = url,
                sourceTestOutcome = null
            )
        }
        viewModelScope.launch(ioDispatcher) {
            settingsStorage.update { it.copy(mapRepositoryUrl = url) }
        }
    }

    /**
     * Test the URL in the field: fetch the region index, validate its schema and count what it offers
     * (spec `map-source-selection` — "Base URL of the repository source is validated before use").
     *
     * The outcome is published in [MapManagerUiState.sourceTestOutcome]; the active source is never
     * changed by a test.
     */
    fun testRepositoryUrl() {
        viewModelScope.launch(ioDispatcher) {
            _uiState.update { it.copy(isTestingSource = true, sourceTestOutcome = null) }
            val url = _uiState.value.repositoryUrlDraft
            val outcome = when (val result = sourceRegistry.repositoryLister(MapSource.repository(url))
                .availableRegions(localeLanguage())) {
                is RegionIndexResult.Loaded -> SourceTestOutcome.Success(
                    url = RepositoryUrlPlanner.regionIndexUrl(url),
                    regionCount = result.regions.size,
                    leafCount = result.leafCount
                )
                is RegionIndexResult.Unusable -> SourceTestOutcome.Failure(
                    url = RepositoryUrlPlanner.regionIndexUrl(url),
                    failure = result.failure
                )
            }
            _uiState.update { it.copy(isTestingSource = false, sourceTestOutcome = outcome) }
        }
    }

    /**
     * Select [target] as the active source.
     *
     * When maps or a basemap of another source exist, the switch is held as a pending plan the screen
     * confirms first; otherwise it is applied immediately (spec `map-source-selection` — "Switching
     * source is gated by a confirmation naming what will be deleted").
     */
    fun selectSource(target: MapSource) {
        viewModelScope.launch(ioDispatcher) {
            val stored = settingsStorage.load()
            // A repository with no URL yet is not something to switch to: reveal the URL field and let
            // the user enter and test it first. Persisting the selection here would be reverted by the
            // empty-URL fallback on the next start (found on device 2026-10-09).
            val resolved = when {
                !target.isRepository -> target
                target.baseUrl.isNotBlank() -> target
                stored.mapRepositoryUrl.isNotBlank() -> MapSource.repository(stored.mapRepositoryUrl)
                else -> {
                    _uiState.update { it.copy(repositoryUrlRevealed = true) }
                    return@launch
                }
            }
            if (resolved.isRepository && sourceRegistry.cleartextRefused(resolved.baseUrl)) {
                val url = RepositoryUrlPlanner.normaliseBaseUrl(resolved.baseUrl)
                _uiState.update {
                    it.copy(error = application.getString(R.string.source_switch_cleartext_blocked, url))
                }
                return@launch
            }
            val plan = switcher.plan(resolved)
            if (plan.isEmpty) {
                applySourceSwitch(resolved, plan)
            } else {
                _uiState.update {
                    it.copy(
                        pendingSourceSwitch = plan,
                        pendingSourceTarget = resolved
                    )
                }
            }
        }
    }

    /** Apply the held switch: it removes the other source's data and persists the new selection. */
    fun confirmSourceSwitch() {
        val target = _uiState.value.pendingSourceTarget ?: return
        val plan = _uiState.value.pendingSourceSwitch ?: MapSourceSwitchPlan(emptyList(), 0L, null, 0L)
        _uiState.update {
            it.copy(
                pendingSourceSwitch = null,
                pendingSourceTarget = null
            )
        }
        viewModelScope.launch(ioDispatcher) { applySourceSwitch(target, plan) }
    }

    /** Drop the held switch: nothing is deleted and the active source stays. */
    fun cancelSourceSwitch() {
        _uiState.update {
            it.copy(
                pendingSourceSwitch = null,
                pendingSourceTarget = null
            )
        }
    }

    /**
     * Remove the other source's data, then persist the new selection.
     *
     * Maps are unregistered through the map manager (not only removed from disk); the basemap's
     * deletion fires the shared reload signal inside [MapSourceSwitcher]; the selection is persisted
     * only once the deletion finished, so a crash cannot leave data deleted under the old source.
     */
    private suspend fun applySourceSwitch(target: MapSource, plan: MapSourceSwitchPlan) {
        val previous = _uiState.value.activeSource

        val failed = MapSourceSwitchUseCase(
            switcher = switcher,
            unregister = { directory ->
                runCatching { deleteMapDirectory(directory.toString()) }
                    .onFailure { Log.w(TAG, "could not unregister ${directory.fileName}") }
            },
            persist = { source -> settingsStorage.update { it.withSelectedMapSource(source) } },
            reloadNotifier = basemapReloadNotifier
        ).switchTo(target, previous, plan)

        // The client must stop using a basemap the switch deleted — and keep using the target's, when it
        // has one (spec `basemap-ui` — "Basemap status clears when its source's data is deleted").
        basemapRegistrar.apply(survivingBasemapDirectory())

        _uiState.update {
            it.copy(
                activeSource = target,
                availableEntries = emptyList(),
                repositoryLeaves = emptyList(),
                repositoryRegionLabels = emptyMap(),
                leafMetadata = emptyMap()
            )
        }
        mapUpdates.onSourceSwitched()
        if (failed.isNotEmpty()) {
            _uiState.update {
                it.copy(
                    error = application.getString(
                        R.string.source_switch_delete_failed,
                        failed.joinToString { it.fileName.toString() }
                    )
                )
            }
        }
        refreshSources()
        refreshInstalledMaps()
        if (target.isRepository) {
            refreshRepositoryRegions()
        } else {
            _uiState.update { it.copy(repositoryLeaves = emptyList(), leafMetadata = emptyMap()) }
            refreshAvailableMaps()
        }
    }

    /**
     * Read the active repository's region index and publish its leaves as tree entries.
     *
     * A leaf's size is not known until its metadata was read, so leaves are published with size 0 and
     * probed on demand (spec `map-repository-source` — "Database metadata is fetched on demand per
     * leaf"; design D5).
     */
    fun refreshRepositoryRegions() {
        viewModelScope.launch(ioDispatcher) {
            val source = _uiState.value.activeSource
            if (!source.isRepository) return@launch
            _uiState.update { it.copy(isLoading = true, error = null) }
            when (val result = sourceRegistry.repositoryLister(source).availableRegions(localeLanguage())) {
                is RegionIndexResult.Loaded -> {
                    val leaves = result.regions.flatMap { it.leaves() }.map { leaf ->
                        AvailableMapEntry(
                            leaf.displayName,
                            leaf.idPath.dropLast(1),
                            "",
                            null,
                            0L,
                            leaf.idPath.joinToString("/"),
                            0L,
                            -1
                        )
                    }
                    _uiState.update {
                        it.copy(
                            isLoading = false,
                            repositoryLeaves = leaves,
                            repositoryRegionLabels = regionLabelsOf(result.regions),
                            availableEntries = leaves + it.availableEntries
                                .filter { entry -> entry.name !in it.repositoryLeaves.map { leaf -> leaf.name } }
                        )
                    }
                }
                is RegionIndexResult.Unusable -> {
                    _uiState.update {
                        it.copy(
                            isLoading = false,
                            error = application.getString(R.string.repository_region_index_unreadable)
                        )
                    }
                }
            }
        }
    }

    /**
     * Read one leaf's metadata from its own version slot, once.
     *
     * @param idPath the leaf's index identifier path
     */
    fun probeLeaf(idPath: List<String>) {
        val key = idPath.joinToString("/")
        val current = _uiState.value.leafMetadata[key]
        if (current is LeafMetadataState.Probing || current is LeafMetadataState.Loaded) return
        val source = _uiState.value.activeSource
        if (!source.isRepository) return
        _uiState.update {
            it.copy(leafMetadata = it.leafMetadata + (key to LeafMetadataState.Probing))
        }
        viewModelScope.launch(ioDispatcher) {
            val state = readLeafMetadata(source, idPath)
            _uiState.update {
                it.copy(
                    leafMetadata = it.leafMetadata + (key to state),
                    repositoryLeaves = it.repositoryLeaves.map { entry -> withMetadata(entry, key, state) },
                    availableEntries = it.availableEntries.map { entry -> withMetadata(entry, key, state) }
                )
            }
        }
    }

    /** Read one leaf's metadata from its own version slot, as the state its row reports. */
    private suspend fun readLeafMetadata(source: MapSource, idPath: List<String>): LeafMetadataState =
        when (val result = sourceRegistry.repositoryLister(source)
            .metadataOf(idPath, sourceRegistry.databaseFormatVersion)) {
            is DatabaseMetadataResult.Loaded -> LeafMetadataState.Loaded(result.metadata)
            is DatabaseMetadataResult.Unusable -> when (result.failure) {
                RepositoryFailure.DatabaseNotPublished ->
                    LeafMetadataState.NotPublished(sourceRegistry.databaseFormatVersion)
                else -> LeafMetadataState.Failed(result.failure)
            }
        }

    /** A row carrying the metadata just read, when the metadata is this row's leaf. */
    private fun withMetadata(entry: AvailableMapEntry, key: String, state: LeafMetadataState): AvailableMapEntry {
        if (entry.serverDirectory != key || state !is LeafMetadataState.Loaded) return entry
        return AvailableMapEntry(
            entry.name, entry.path, entry.description, entry.provider,
            state.metadata.totalSizeBytes, entry.serverDirectory,
            entry.creationTimestamp, state.metadata.typeConfigVersion
        )
    }

    /** Probe every leaf below an expanded directory that has no metadata yet. */
    fun probeLeavesUnder(directoryKey: String) {
        val leaves = _uiState.value.repositoryLeaves.filter { entry ->
            val key = entry.serverDirectory.orEmpty()
            key.startsWith("$directoryKey/") && _uiState.value.leafMetadata[key] !is LeafMetadataState.Loaded
        }
        leaves.forEach { entry -> probeLeaf(entry.serverDirectory.orEmpty().split("/")) }
    }

    /** The metadata state of a repository leaf, for its row's status text. */
    fun leafStateOf(entry: AvailableMapEntry): LeafMetadataState? =
        entry.serverDirectory?.let { _uiState.value.leafMetadata[it] }

    /** The user's language, used for the repository's localized names. */
    private fun localeLanguage(): String =
        java.util.Locale.getDefault().toLanguageTag()

    /** Flatten an index tree into `identifier path -> localized name`, for the tree's group rows. */
    private fun regionLabelsOf(regions: List<IndexRegion>): Map<String, String> {
        val labels = mutableMapOf<String, String>()
        fun walk(region: IndexRegion) {
            labels[region.idPath.joinToString("/")] = region.displayName
            region.children.forEach(::walk)
        }
        regions.forEach(::walk)
        return labels
    }

    private companion object {
        private const val TAG = "MapManagerVM"
        private const val DOWNLOAD_CANCELLED = "Download cancelled"
    }
}
