package com.naviveylin.core.mapsource.port

/**
 * One basemap version a repository publishes.
 *
 * @param typeConfigVersion the database format version of that basemap slot, which is also its slot
 *        directory name (`v<typeConfigVersion>`)
 * @param changedAt the change time the manifest states for it, or null when absent
 */
data class BasemapVersion(
    val typeConfigVersion: Int,
    val changedAt: String?
)

/** What a repository offers as a basemap. */
sealed interface BasemapAvailability {

    /** A basemap version this client can read is published. */
    data class Available(val version: BasemapVersion) : BasemapAvailability

    /** The repository publishes no basemap, or none this client can read (not an error — the basemap is optional). */
    data object Unavailable : BasemapAvailability

    /** The manifest could not be read for a reason worth reporting (transport, malformed document). */
    data class Failed(val failure: RepositoryFailure) : BasemapAvailability
}

/** Outcome of reading a basemap availability manifest. */
sealed interface BasemapManifestResult {

    /** The versions the manifest names, newest first, restricted to what this client can read. */
    data class Loaded(val versions: List<BasemapVersion>) : BasemapManifestResult

    /** The manifest could not be used; [failure] says why. */
    data class Unusable(val failure: RepositoryFailure) : BasemapManifestResult
}
