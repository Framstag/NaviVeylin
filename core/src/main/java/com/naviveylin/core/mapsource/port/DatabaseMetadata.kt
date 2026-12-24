package com.naviveylin.core.mapsource.port

/**
 * One data file of a repository database, as the database's metadata (`db.json`) declares it.
 *
 * A file whose metadata omits its size or its CRC-32 cannot be verified; the download planner
 * refuses such an inventory rather than installing a file it could not check (spec
 * `map-repository-source` — "Download follows the metadata's file inventory and verifies every
 * file"). The file stays listed here so the refusal can name it.
 */
data class DatabaseFile(
    /** File name relative to the database directory, e.g. `map.lib`. */
    val name: String,
    /** Declared size in bytes, or null when the metadata omits it. */
    val sizeBytes: Long?,
    /** Declared CRC-32 (IEEE 802.3, as `java.util.zip.CRC32` computes it), or null when omitted. */
    val crc32: Long?
) {

    /** True when this file can be checked against its declared size and checksum. */
    val isVerifiable: Boolean
        get() = sizeBytes != null && crc32 != null
}

/**
 * A repository database's metadata: everything needed to verify and install it.
 *
 * Repository format: `Documentation/MapRepository.md` §1.3 (the file is written by the import tool
 * and copied verbatim to the server).
 */
data class DatabaseMetadata(
    /** Database format version of this database. */
    val typeConfigVersion: Int,
    /** Creation timestamp as the metadata states it, or null when absent. */
    val generatedAt: String?,
    /** The data files, in the order the metadata lists them. */
    val files: List<DatabaseFile>
) {

    /** Total declared size of all files in bytes. */
    val totalSizeBytes: Long
        get() = files.sumOf { it.sizeBytes ?: 0L }
}

/** Outcome of reading a database's metadata. */
sealed interface DatabaseMetadataResult {

    /** The metadata was read and names at least one data file. */
    data class Loaded(val metadata: DatabaseMetadata) : DatabaseMetadataResult

    /** The metadata could not be used; [failure] says why. */
    data class Unusable(val failure: RepositoryFailure) : DatabaseMetadataResult
}
