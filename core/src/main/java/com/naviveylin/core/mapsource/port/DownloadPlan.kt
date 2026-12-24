package com.naviveylin.core.mapsource.port

/** One file a download will fetch, with everything needed to verify it. */
data class PlannedFile(
    /** File name inside the version slot. */
    val name: String,
    /** Absolute URL to fetch. */
    val url: String,
    /** Declared size in bytes. */
    val sizeBytes: Long,
    /** Declared CRC-32. */
    val crc32: Long
)

/** Outcome of planning a database download. */
sealed interface DownloadPlanResult {

    /**
     * The files to fetch, in the order to write them: every data file first, the database's type
     * configuration last, so an interrupted download never leaves a directory that is complete
     * apart from the type configuration — that directory would be recognised as a map (spec
     * `map-repository-source` — "The type configuration is installed last").
     */
    data class Planned(val files: List<PlannedFile>) : DownloadPlanResult {

        /** Sum of the declared sizes of every planned file. */
        val totalBytes: Long
            get() = files.sumOf { it.sizeBytes }
    }

    /** The inventory cannot be installed; [failure] says why. */
    data class Refused(val failure: RepositoryFailure) : DownloadPlanResult
}
