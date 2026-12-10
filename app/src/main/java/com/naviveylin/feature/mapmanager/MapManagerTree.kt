package com.naviveylin.feature.mapmanager

import com.framstag.libosmscout.client.AvailableMapEntry

/**
 * The result of toggling a tree group row: the new expanded set and whether the row was *just* expanded
 * (which is when its leaves' metadata must be read).
 *
 * Extracted from the screen because the inline form of this condition was inverted once and nothing
 * noticed: the row simply showed no size, and only the device run made it visible (2026-10-09).
 */
data class ExpandedToggle(val expanded: Set<String>, val justExpanded: Boolean)

/** Toggle [dirKey] in [expanded]; [ExpandedToggle.justExpanded] is true only when it was closed. */
internal fun toggleExpandedDirs(expanded: Set<String>, dirKey: String): ExpandedToggle {
    val wasExpanded = dirKey in expanded
    return ExpandedToggle(
        expanded = if (wasExpanded) expanded - dirKey else expanded + dirKey,
        justExpanded = !wasExpanded
    )
}

/** A flattened tree item for display in LazyColumn. */
data class TreeItemData(
    val id: String,
    val label: String,
    val depth: Int,
    val entry: AvailableMapEntry?,
    val isDirectory: Boolean,
    val isExpanded: Boolean = false
)

/** Build a flat list of tree items from the hierarchical AvailableMapEntry list. */
internal fun buildTreeItems(
    entries: List<AvailableMapEntry>,
    expandedDirs: Set<String> = emptySet(),
    regionLabels: Map<String, String> = emptyMap()
): List<TreeItemData> = MapTreeBuilder(entries, expandedDirs, regionLabels).items()

/**
 * One [buildTreeItems] derivation: the entries grouped by path, the directory prefixes they imply, and the
 * node walk that flattens the two into display order.
 *
 * A class rather than a nested function of [buildTreeItems], because the walk keeps three derived maps
 * beside its recursion and those are what a reader needs in one place.
 */
private class MapTreeBuilder(
    entries: List<AvailableMapEntry>,
    private val expandedDirs: Set<String>,
    private val regionLabels: Map<String, String>
) {
    private val result = mutableListOf<TreeItemData>()

    // Group entries by their path
    private val byPath: Map<String, List<AvailableMapEntry>> =
        entries.groupBy { it.path.joinToString("/") }

    // Every unique path prefix, i.e. every path that can be a directory
    private val allDirKeys: Set<String> = entries
        .flatMap { entry ->
            entry.path.runningFold("") { cumulative, segment ->
                if (cumulative.isEmpty()) segment else "$cumulative/$segment"
            }.drop(1)
        }
        .toSet()

    /** The flattened tree, root first. */
    fun items(): List<TreeItemData> {
        addNodes("", 0)
        return result
    }

    /** Add the nodes under [parentKey], and everything below a directory the user expanded. */
    private fun addNodes(parentKey: String, depth: Int) {
        // Add subdirectories (path segments that are direct children of parentKey)
        val prefix = if (parentKey.isEmpty()) "" else "$parentKey/"
        val childDirKeys = allDirKeys.filter { it.startsWith(prefix) && it != parentKey }
            .map { it.removePrefix(prefix) }
            .filter { !it.contains("/") }
            .sorted()

        for (dirName in childDirKeys) {
            val dirKey = if (parentKey.isEmpty()) dirName else "$parentKey/$dirName"
            val parentPath = if (parentKey.isEmpty()) emptyList() else parentKey.split("/")
            val dirEntry = AvailableMapEntry(dirName, parentPath, "")
            result.add(TreeItemData(
                id = "dir-$dirKey",
                // A repository's path segment is its identifier; the index's localized name is shown
                // when it knows one (spec `map-repository-source` — "Tree rendered with localized
                // names"). A provider's segment is already the name it publishes.
                label = regionLabels[dirKey] ?: dirName,
                depth = depth,
                entry = dirEntry,
                isDirectory = true,
                isExpanded = dirKey in expandedDirs
            ))
            if (dirKey in expandedDirs) {
                addNodes(dirKey, depth + 1)
            }
        }

        // Add leaf entries at this path level
        val leaves = byPath[parentKey]?.filter { !it.isDirectory }?.sortedBy { it.name } ?: emptyList()
        for (leaf in leaves) {
            result.add(TreeItemData(
                id = "leaf-$parentKey/${leaf.name}",
                label = leaf.name,
                depth = depth,
                entry = leaf,
                isDirectory = false
            ))
        }
    }
}
