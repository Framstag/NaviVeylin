package com.naviveylin.core.mapsource

import com.naviveylin.core.mapsource.port.DatabaseMetadataResult
import com.naviveylin.core.mapsource.port.DownloadPlanResult
import com.naviveylin.core.mapsource.port.MapSource
import com.naviveylin.core.mapsource.port.RegionIndexResult
import com.naviveylin.core.mapsource.port.RepositoryDownloadPlanResult
import com.naviveylin.core.mapsource.port.RepositoryFailure
import com.naviveylin.core.mapsource.port.RepositoryFetcher
import com.naviveylin.core.mapsource.port.RepositoryUrlPlanner
import com.naviveylin.core.mapsource.port.TextFetch
import kotlinx.coroutines.sync.Semaphore

/**
 * Bounds repository metadata probes running at the same time.
 *
 * One instance is shared by update comparisons and repository-tree leaf probes, so the bound applies
 * across both paths rather than separately to each caller.
 */
class MetadataProbeLimiter(permits: Int = DEFAULT_PERMITS) {

    init {
        require(permits > 0) { "a metadata probe limiter needs at least one permit" }
    }

    private val semaphore = Semaphore(permits)

    /** Run [probe] while holding one permit, releasing it when the probe settles. */
    suspend fun <T> withPermit(probe: suspend () -> T): T {
        semaphore.acquire()
        return try {
            probe()
        } finally {
            semaphore.release()
        }
    }

    companion object {
        /** The owner's settled bound for concurrent repository metadata probes. */
        const val DEFAULT_PERMITS = 4
    }
}

/**
 * Lists what a source offers, and reads one leaf's database metadata from its own version slot.
 *
 * One implementation per source family that speaks the repository protocol; the built-in provider's
 * listing is read through the provider listing the native layer parses, so it has no implementation of
 * this class (design D7, D1).
 */
class RepositorySource(
    private val fetcher: RepositoryFetcher,
    /** The repository source, the same one the metadata was fetched from. */
    val source: MapSource,
    /** The shared bound on repository metadata probes. */
    private val metadataProbeLimiter: MetadataProbeLimiter = MetadataProbeLimiter()
) {

    init {
        require(source.isRepository) { "a repository source needs a base URL" }
    }

    /**
     * @param language the user's language tag, e.g. `de` or `de-AT`
     * @return the regions the source offers, or the reason they could not be listed
     */
    suspend fun availableRegions(language: String): RegionIndexResult {
        RepositoryUrlPlanner.sourceRefusal(source.baseUrl)?.let { return RegionIndexResult.Unusable(it) }
        val url = RepositoryUrlPlanner.regionIndexUrl(source.baseUrl)
        return when (val fetched = fetcher.text(url)) {
            is TextFetch.Loaded -> RegionIndexParser.parse(fetched.body, language)
            is TextFetch.Failed -> RegionIndexResult.Unusable(fetched.failure)
        }
    }

    /**
     * Read one leaf's database metadata from its own version slot.
     *
     * @param idPath the leaf's index identifier path
     * @param databaseFormatVersion the version this client reads
     * @return the metadata, or the reason it is unusable — including
     *         [RepositoryFailure.DatabaseNotPublished] when the slot does not exist
     */
    suspend fun metadataOf(
        idPath: List<String>,
        databaseFormatVersion: Int
    ): DatabaseMetadataResult {
        RepositoryUrlPlanner.sourceRefusal(source.baseUrl)
            ?.let { return DatabaseMetadataResult.Unusable(it) }
        val url = RepositoryUrlPlanner.metadataUrl(source.baseUrl, idPath, databaseFormatVersion)
        return when (val fetched = metadataProbeLimiter.withPermit { fetcher.text(url) }) {
            is TextFetch.Loaded -> DatabaseMetadataParser.parse(fetched.body, databaseFormatVersion)
            is TextFetch.Failed -> when (fetched.failure) {
                is RepositoryFailure.HttpStatus ->
                    DatabaseMetadataResult.Unusable(RepositoryFailure.DatabaseNotPublished)
                else -> DatabaseMetadataResult.Unusable(fetched.failure)
            }
        }
    }

    /**
     * Read a database's metadata document and plan its download in one step, so the plan and the
     * document it was built from cannot diverge.
     *
     * @return the plan with the document to store, or the reason the database must not be installed
     */
    suspend fun planDownload(
        idPath: List<String>,
        databaseFormatVersion: Int
    ): RepositoryDownloadPlanResult {
        RepositoryUrlPlanner.sourceRefusal(source.baseUrl)
            ?.let { return RepositoryDownloadPlanResult.Refused(it) }
        val url = RepositoryUrlPlanner.metadataUrl(source.baseUrl, idPath, databaseFormatVersion)
        val document = when (val fetched = fetcher.text(url)) {
            is TextFetch.Loaded -> fetched.body
            is TextFetch.Failed -> return RepositoryDownloadPlanResult.Refused(
                if (fetched.failure is RepositoryFailure.HttpStatus) {
                    RepositoryFailure.DatabaseNotPublished
                } else {
                    fetched.failure
                }
            )
        }
        val metadata = when (val parsed = DatabaseMetadataParser.parse(document, databaseFormatVersion)) {
            is DatabaseMetadataResult.Loaded -> parsed.metadata
            is DatabaseMetadataResult.Unusable -> return RepositoryDownloadPlanResult.Refused(parsed.failure)
        }
        return when (val plan = DownloadPlan.forDatabase(
            source.baseUrl, idPath, metadata, databaseFormatVersion
        )) {
            is DownloadPlanResult.Planned -> RepositoryDownloadPlanResult.Planned(
                plan = plan,
                metadataDocument = document,
                metadata = metadata
            )
            is DownloadPlanResult.Refused -> RepositoryDownloadPlanResult.Refused(plan.failure)
        }
    }
}

