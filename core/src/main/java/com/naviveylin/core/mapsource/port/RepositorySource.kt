package com.naviveylin.core.mapsource.port

/** Outcome of reading a database's metadata and planning its download. */
sealed interface RepositoryDownloadPlanResult {

    /** Everything needed to run the download. */
    data class Planned(
        val plan: DownloadPlanResult.Planned,
        val metadataDocument: String,
        val metadata: DatabaseMetadata
    ) : RepositoryDownloadPlanResult

    /** The database must not be installed; [failure] says why. */
    data class Refused(val failure: RepositoryFailure) : RepositoryDownloadPlanResult
}
