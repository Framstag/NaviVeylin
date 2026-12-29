package com.naviveylin.platform.mapmanager

import com.naviveylin.feature.mapmanager.UpdateTransferState
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.naviveylin.core.mapsource.port.BasemapAvailability as RepositoryAvailability
import com.naviveylin.core.mapsource.port.DownloadOutcome
import com.naviveylin.core.mapsource.port.MapSource
import com.naviveylin.core.mapsource.port.MapUpdateItem
import com.naviveylin.core.mapsource.port.MapUpdateKind
import com.naviveylin.core.mapsource.port.RepositoryFailure
import com.naviveylin.R
import com.naviveylin.service.MapDownloadService
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import java.nio.file.Files
import java.nio.file.Path

/** Run the update check now, whatever the daily throttle says (spec `map-updates` — the manual check). */
fun MapManagerViewModel.checkForUpdates() {
    mapUpdates.checkNow()
}

/** Update one installation the section lists. */
fun MapManagerViewModel.update(item: MapUpdateItem) {
    enqueueUpdates(listOf(item))
}

/** Update every installation the section lists, one transfer at a time. */
fun MapManagerViewModel.updateAll() {
    enqueueUpdates(updates.value.updates)
}

/** Cancel one running update transfer; its partial data is removed by the install path. */
fun MapManagerViewModel.cancelUpdate(directoryName: String) {
    cancelledUpdates += directoryName
}

/** Dismiss a failed update's message; the row returns to its update action. */
fun MapManagerViewModel.dismissUpdateError(directoryName: String) {
    updateTransfers.remove(directoryName)
    publishUpdateTransfers()
}

/**
 * Run [items] as a queue: one transfer at a time, each cancellable on its own, a failure reported for its
 * own item and never stopping the rest (spec `map-updates` — "Updating every listed item is a queue").
 *
 * The queue recomputes the list from the source when it is done: what was just installed is no longer an
 * update, and the check is what says so.
 */
internal fun MapManagerViewModel.enqueueUpdates(items: List<MapUpdateItem>) {
    if (items.isEmpty()) return
    // A fresh request is the user asking for these updates now, so a cancellation of an earlier attempt
    // does not apply to it.
    cancelledUpdates.clear()
    viewModelScope.launch(ioDispatcher) {
        updateQueueMutex.withLock {
            _uiState.update { it.copy(isUpdating = true) }
            isUpdating = true
            syncUpdateService()
            try {
                items.forEach { item -> runUpdate(item) }
            } finally {
                isUpdating = false
                syncUpdateService()
                _uiState.update { it.copy(isUpdating = false) }
            }
        }
        mapUpdates.checkNow()
    }
}

/** Run one update transfer and record its outcome. */
internal suspend fun MapManagerViewModel.runUpdate(item: MapUpdateItem) {
    val source = _uiState.value.activeSource
    if (!source.isRepository) return
    if (item.directoryName in cancelledUpdates) {
        // The user cancelled this one while it was still queued: it must not run at all, or a cancel would
        // be undone by the queue reaching the item it was meant to stop.
        updateTransfers[item.directoryName] =
            UpdateTransferState.Failed(application.getString(R.string.update_cancelled))
        publishUpdateTransfers()
        return
    }
    updateTransfers[item.directoryName] = UpdateTransferState.Transferring(0)
    publishUpdateTransfers()

    val outcome = when (item.kind) {
        MapUpdateKind.REGION -> installRegionUpdate(item, source)
        MapUpdateKind.BASEMAP -> installBasemapUpdate(source)
    }

    when (outcome) {
        DownloadOutcome.Completed -> updateTransfers.remove(item.directoryName)
        else -> updateTransfers[item.directoryName] = UpdateTransferState.Failed(updateFailureText(outcome))
    }
    publishUpdateTransfers()
}

/**
 * Replace an installed regional database with the version the repository publishes, and let the running
 * client render it.
 */
internal suspend fun MapManagerViewModel.installRegionUpdate(item: MapUpdateItem, source: MapSource): DownloadOutcome {
    val idPath = item.idPath ?: return DownloadOutcome.Failed(RepositoryFailure.NoFilesPublished)
    val outcome = sourceRegistry.databaseInstaller().install(
        source = source,
        idPath = idPath,
        targetDirectory = storageManager.mapsRootDir.resolve(item.directoryName),
        isCancelled = { item.directoryName in cancelledUpdates },
        onProgress = { done, total -> publishUpdateProgress(item.directoryName, done, total) }
    )
    if (outcome == DownloadOutcome.Completed) {
        // The installed directory keeps its name and its marker; the client re-opens the set and the
        // renderers drop what was drawn from the data that is gone.
        mapDataRegistrar.apply()
    }
    return outcome
}

/** Replace the installed basemap with the version the repository's manifest publishes. */
internal suspend fun MapManagerViewModel.installBasemapUpdate(source: MapSource): DownloadOutcome {
    val basemap = sourceRegistry.repositoryBasemap(source)
    val version = when (val availability = basemap.availableVersion()) {
        is RepositoryAvailability.Available -> availability.version
        RepositoryAvailability.Unavailable, is RepositoryAvailability.Failed ->
            return DownloadOutcome.Failed(RepositoryFailure.DatabaseNotPublished)
    }
    val basemapDirectory = basemapManager.getBasemapDirectory()
    val outcome = basemap.install(
        version = version,
        basemapDirectory = basemapDirectory,
        isCancelled = { basemapDirectory.fileName.toString() in cancelledUpdates },
        onProgress = { done, total ->
            publishUpdateProgress(basemapDirectory.fileName.toString(), done, total)
        }
    )
    if (outcome == DownloadOutcome.Completed) {
        basemapRegistrar.apply(basemapDirectory.toString())
    }
    return outcome
}

/** Publish one transfer's progress: the row's own state, the service notification and the shared state. */
internal fun MapManagerViewModel.publishUpdateProgress(directoryName: String, done: Long, total: Long) {
    val percent = if (total > 0L) ((done * 100) / total).toInt().coerceIn(0, 99) else 0
    if (progressThrottle.shouldPublishState(directoryName, percent)) {
        updateTransfers[directoryName] = UpdateTransferState.Transferring(percent)
        publishUpdateTransfers()
    }
    if (progressThrottle.shouldUpdateService()) {
        MapDownloadService.update(application, 1)
    }
}

internal fun MapManagerViewModel.publishUpdateTransfers() {
    _uiState.update { it.copy(updateTransfers = updateTransfers.toMap()) }
}

/** Hold the download service for the whole queue rather than start and stop it per item. */
internal fun MapManagerViewModel.syncUpdateService() {
    if (isUpdating) {
        MapDownloadService.start(application)
    } else {
        MapDownloadService.stop(application)
    }
}

/** The user-actionable text for an update that did not complete. */
internal fun MapManagerViewModel.updateFailureText(outcome: DownloadOutcome): String = when (outcome) {
    DownloadOutcome.Cancelled -> application.getString(R.string.update_cancelled)
    is DownloadOutcome.Failed -> when (val failure = outcome.failure) {
        is RepositoryFailure.VerificationFailed ->
            application.getString(R.string.map_download_checksum_failed, failure.fileName)
        RepositoryFailure.DatabaseNotPublished ->
            application.getString(R.string.map_download_not_published)
        is RepositoryFailure.HttpStatus ->
            application.getString(R.string.map_download_http_failed, failure.status)
        RepositoryFailure.InstallFailed ->
            application.getString(R.string.update_install_failed)
        else -> application.getString(R.string.map_download_failed)
    }
    DownloadOutcome.Completed -> ""
}
