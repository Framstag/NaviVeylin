package com.naviveylin.core.mapsource.port

/**
 * A repository's region index (`names.json`), read into the tree the available-maps UI consumes.
 *
 * The index defines both the hierarchy and the localized display names, and its leaf identifiers
 * define where the corresponding database is published (spec `map-repository-source` — "Region
 * index drives the available-maps tree", "A repository database's directory name comes from the
 * index, not the display name"; repository format: `Documentation/MapRepository.md` §1.2).
 */
data class IndexRegion(
    /** Identifier of this node, unique among its siblings. */
    val id: String,
    /** Identifiers from the root down to and including this node. */
    val idPath: List<String>,
    /** Name to show for this node, never blank. */
    val displayName: String,
    /** Child regions; empty for a leaf. */
    val children: List<IndexRegion>
) {

    /** True when this node names an import rather than grouping regions. */
    val isLeaf: Boolean
        get() = children.isEmpty()

    /** Every leaf of this subtree, in index order. */
    fun leaves(): List<IndexRegion> =
        if (isLeaf) listOf(this) else children.flatMap { it.leaves() }
}

/** Outcome of reading a region index. */
sealed interface RegionIndexResult {

    /** The index was read: its top-level regions and the number of leaves in the whole tree. */
    data class Loaded(val regions: List<IndexRegion>, val leafCount: Int) : RegionIndexResult

    /** The index could not be used; [failure] says why. */
    data class Unusable(val failure: RepositoryFailure) : RegionIndexResult
}
