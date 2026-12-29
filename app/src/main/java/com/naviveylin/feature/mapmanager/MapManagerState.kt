package com.naviveylin.feature.mapmanager

import com.framstag.libosmscout.client.AvailableMapEntry

/** State of a single map entry in the unified tree. */
data class MapEntryState(
    val entry: AvailableMapEntry,
    val downloadState: DownloadState = DownloadState.Available,
    val progress: Int = 0,       // 0-100
    val statusText: String = "",
    val downloadHandle: String? = null
)

enum class DownloadState {
    Available,
    Downloading,
    Installed,
    Error
}

/**
 * The state of one update transfer this screen runs.
 *
 * The progress and cancel action are shown on the installed row, in the updates row and in the
 * active-downloads section (spec `map-updates` — "An installed map row reflects its available update and
 * transfer").
 */
sealed interface UpdateTransferState {

    /** The transfer runs; [progress] is the percentage done. */
    data class Transferring(val progress: Int) : UpdateTransferState

    /** The transfer did not complete; [message] says so in the user's words and stays until dismissed. */
    data class Failed(val message: String) : UpdateTransferState
}