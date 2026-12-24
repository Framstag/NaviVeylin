package com.naviveylin.core.mapsource

import com.naviveylin.core.mapsource.port.DatabaseMetadata
import com.naviveylin.core.mapsource.port.DownloadPlanResult
import com.naviveylin.core.mapsource.port.PlannedFile
import com.naviveylin.core.mapsource.port.RepositoryFailure
import com.naviveylin.core.mapsource.port.RepositoryUrlPlanner

/**
 * Builds the file list of a database download from the database's own metadata — never from a fixed
 * file list (spec `map-repository-source` — "Only the files the metadata names are fetched").
 */
object DownloadPlan {

    /**
     * @param baseUrl the repository's base URL, the same one the metadata was fetched from
     * @param idPath the leaf's index identifier path
     * @param metadata the database's metadata
     * @param databaseFormatVersion the version this client reads, which names the version slot
     * @return the plan, or the reason the database must not be installed
     */
    fun forDatabase(
        baseUrl: String,
        idPath: List<String>,
        metadata: DatabaseMetadata,
        databaseFormatVersion: Int
    ): DownloadPlanResult {
        val unverifiable = metadata.files.firstOrNull { !it.isVerifiable }
        if (unverifiable != null) {
            return DownloadPlanResult.Refused(RepositoryFailure.VerificationFailed(unverifiable.name))
        }

        val planned = metadata.files.map { file ->
            PlannedFile(
                name = file.name,
                url = RepositoryUrlPlanner.fileUrl(baseUrl, idPath, databaseFormatVersion, file.name),
                sizeBytes = file.sizeBytes!!,
                crc32 = file.crc32!!
            )
        }
        return DownloadPlanResult.Planned(planned.sortedWith(typeConfigurationLast))
    }

    /** Data files keep their metadata order; the type configuration moves to the end. */
    private val typeConfigurationLast = compareBy<PlannedFile> {
        if (it.name == DatabaseMetadataParser.TYPE_CONFIGURATION_FILE_NAME) 1 else 0
    }
}
