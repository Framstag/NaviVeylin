package com.naviveylin.core.mapsource.port

/**
 * What an installed directory records about the source it came from.
 *
 * @param sourceKind the family of the source that installed it
 * @param baseUrl the repository's base URL, or null for the built-in provider
 * @param databaseVersion the installed database format version, or null when unknown
 */
data class MapSourceRecord(
    val sourceKind: MapSourceKind,
    val baseUrl: String?,
    val databaseVersion: Int?
) {

    /** @return the source identity this record describes */
    fun toSource(): MapSource =
        if (sourceKind == MapSourceKind.REPOSITORY && !baseUrl.isNullOrBlank()) {
            MapSource.repository(baseUrl)
        } else {
            MapSource.BuiltInProvider
        }

    companion object {

        /** The record a directory without a readable marker is attributed to. */
        val BuiltInProvider = MapSourceRecord(MapSourceKind.BUILT_IN_PROVIDER, null, null)
    }
}

/** Outcome of reading a directory's source marker. */
sealed interface SourceMarkerRead {

    /** The directory carries a readable marker. */
    data class Present(val record: MapSourceRecord) : SourceMarkerRead

    /** The directory carries no marker: it was installed before this change, or by a tool that does not write one. */
    data object Absent : SourceMarkerRead

    /** The directory carries a marker that could not be read; it is treated as the built-in provider. */
    data object Unreadable : SourceMarkerRead
}
