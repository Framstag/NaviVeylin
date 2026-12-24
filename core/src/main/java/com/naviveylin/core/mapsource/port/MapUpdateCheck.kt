package com.naviveylin.core.mapsource.port

/** Which kind of repository data an installation holds. */
enum class MapUpdateKind {

    /** A regional database installed from one index leaf. */
    REGION,

    /** The world basemap slot. */
    BASEMAP
}

/** What the comparison found for one installation. */
sealed interface UpdateState {

    /** The repository publishes nothing newer than what is installed. */
    data object UpToDate : UpdateState

    /**
     * The repository publishes something newer.
     *
     * @param downloadBytes the size of the published version's files as its metadata declares them
     */
    data class UpdateAvailable(val downloadBytes: Long) : UpdateState

    /**
     * The repository no longer publishes the version slot this client reads.
     *
     * The installation stays installed and usable — a missing slot is not a reason to remove data.
     */
    data object NoLongerOffered : UpdateState

    /**
     * The comparison could not be made.
     *
     * @param failure what the request or document reported, or null when the installation could not be
     *        matched to a single index leaf, so there was nothing to compare it with
     */
    data class Unknown(val failure: RepositoryFailure? = null) : UpdateState
}

/**
 * One installation the check compared.
 *
 * @param kind which kind of repository data this is
 * @param directoryName the installed directory's name, the installation's identity in a log line
 * @param displayName the name the region index gives this installation, or null for a basemap (which no
 *        index names — the surface that shows it owns its label, `:core` owns no wording)
 * @param idPath the index identifier path of the leaf this installation came from, or null when it could
 *        not be matched to exactly one leaf
 * @param state what the comparison found
 */
data class MapUpdateItem(
    val kind: MapUpdateKind,
    val directoryName: String,
    val displayName: String?,
    val idPath: List<String>?,
    val state: UpdateState
)

/**
 * Outcome of comparing an installation with its repository.
 */
sealed interface MapUpdateCheckResult {

    /**
     * The comparison ran; every installation of this source carries its own state.
     *
     * @param items one entry per installation that was compared
     * @param leftoverStaging directories a previous update attempt left behind, named by their target —
     *        staging data is recognised rather than hidden, and is never compared as an installation or
     *        listed as an update (see [SlotInstall.stagingTargetOf])
     */
    data class Compared(
        val items: List<MapUpdateItem>,
        val leftoverStaging: List<String> = emptyList()
    ) : MapUpdateCheckResult

    /** The comparison could not run at all; [failure] says why. */
    data class Failed(val failure: RepositoryFailure) : MapUpdateCheckResult
}
