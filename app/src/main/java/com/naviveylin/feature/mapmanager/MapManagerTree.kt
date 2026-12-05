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
): List<TreeItemData> {
    val result = mutableListOf<TreeItemData>()

    // Group entries by their path
    val byPath = mutableMapOf<String, MutableList<AvailableMapEntry>>()
    for (e in entries) {
        val key = e.path.joinToString("/")
        byPath.getOrPut(key) { mutableListOf() }.add(e)
    }

    // Collect all unique path prefixes (potential directories)
    val allDirKeys = mutableSetOf<String>()
    for (e in entries) {
        var cum = ""
        for (seg in e.path) {
            cum = if (cum.isEmpty()) seg else "$cum/$seg"
            allDirKeys.add(cum)
        }
    }

    // Recursively add nodes starting from a given path key
    fun addNodes(parentKey: String, depth: Int) {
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

    // Start from root
    addNodes("", 0)
    return result
}
