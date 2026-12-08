package com.naviveylin.platform.favourites

import com.framstag.libosmscout.client.FavoriteLocation
import com.framstag.libosmscout.client.StarredFavoriteLocation
import com.naviveylin.R
import com.naviveylin.data.FavoriteRepository
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/**
 * Standalone fake that mirrors FavoriteRepository's interface for ViewModel testing.
 * Does NOT extend FavoriteRepository to avoid triggering OSMScoutClient's native lib loading.
 */
class FakeFavRepo {
    private val _favorites = MutableStateFlow<Map<String, List<FavoriteLocation>>>(emptyMap())
    val favorites: StateFlow<Map<String, List<FavoriteLocation>>> = _favorites.asStateFlow()

    /**
     * The group order channel, mirroring `FavoriteRepository.groupOrder`: a `List`
     * compares ordered, so a reorder emits here even when the group map does not
     * change (which it does not when the groups are empty).
     */
    private val _groupOrder = MutableStateFlow<List<String>>(emptyList())
    val groupOrder: StateFlow<List<String>> = _groupOrder.asStateFlow()

    private val groups = mutableMapOf<String, MutableList<FavoriteLocation>>()
    private val groupColors = mutableMapOf<String, String>()
    private val starredFavs = mutableSetOf<Pair<String, String>>()

    /**
     * The starred order as (group, favorite name) pairs, in order. Mirrors the store's
     * one order across all groups: starring appends at the end, unstarring removes the
     * entry, a cross-group move keeps the entry's place (the favorite object travels).
     */
    private val starredOrderList = mutableListOf<Pair<String, String>>()

    /**
     * The starred-order channel, mirroring `FavoriteRepository.starredOrder`. A `List`
     * compares ordered, so a starred reorder emits here even when the group map does
     * not change.
     */
    private val _starredOrder = MutableStateFlow<List<StarredFavoriteLocation>>(emptyList())
    val starredOrder: StateFlow<List<StarredFavoriteLocation>> = _starredOrder.asStateFlow()

    val groupColorsSnapshot: Map<String, String> get() = groupColors.toMap()
    val starredSnapshot: Set<Pair<String, String>> get() = starredFavs.toSet()

    /** Number of [moveFavorite] invocations. */
    var moveFavoriteCalls = 0

    /** When set, [moveFavorite] waits for it — used to exercise the in-flight guard. */
    var moveFavoriteGate: CompletableDeferred<Unit>? = null

    /** When false, [moveFavorite] reports failure without changing the order. */
    var moveFavoriteSucceeds = true

    /** Number of [moveFavoriteToGroup] invocations. */
    var moveFavoriteToGroupCalls = 0

    /** When set, [moveFavoriteToGroup] waits for it — used to exercise the in-flight guard. */
    var moveFavoriteToGroupGate: CompletableDeferred<Unit>? = null

    /** When false, [moveFavoriteToGroup] reports failure without changing anything. */
    var moveFavoriteToGroupSucceeds = true

    /** Recorded [moveGroup] requests as (group name, target index), in call order. */
    val moveGroupCalls = mutableListOf<Pair<String, Int>>()

    /** When set, [moveGroup] waits for it — used to exercise the in-flight guard. */
    var moveGroupGate: CompletableDeferred<Unit>? = null

    /** When false, [moveGroup] reports failure without changing the order. */
    var moveGroupSucceeds = true

    suspend fun addGroup(name: String): Boolean {
        if (groups.containsKey(name)) return false
        groups[name] = mutableListOf()
        refreshState()
        return true
    }

    suspend fun deleteGroup(name: String): Boolean {
        if (!groups.containsKey(name)) return false
        groups.remove(name)
        groupColors.remove(name)
        starredFavs.removeIf { it.first == name }
        refreshState()
        return true
    }

    suspend fun addFavorite(groupName: String, favName: String, lat: Double, lon: Double): Boolean {
        val group = groups[groupName] ?: return false
        if (group.any { it.name == favName }) return false
        group.add(FavoriteLocation(favName, lat, lon))
        refreshState()
        return true
    }

    suspend fun moveFavorite(groupName: String, favName: String, newIndex: Int): Boolean {
        moveFavoriteCalls++
        moveFavoriteGate?.await()
        if (!moveFavoriteSucceeds) return false
        val group = groups[groupName] ?: return false
        val currentIndex = group.indexOfFirst { it.name == favName }
        if (currentIndex < 0) return false
        val fav = group.removeAt(currentIndex)
        group.add(newIndex.coerceIn(0, group.size), fav)
        refreshState()
        return true
    }

    /**
     * Mirrors the repository contract: a missing destination group is created as
     * part of the move, an unknown source group or favorite fails, and a destination
     * already holding that name is refused without touching either group.
     */
    suspend fun moveFavoriteToGroup(
        sourceGroup: String, favName: String, targetGroup: String, newIndex: Int
    ): Boolean {
        moveFavoriteToGroupCalls++
        moveFavoriteToGroupGate?.await()
        if (!moveFavoriteToGroupSucceeds) return false
        if (!groups.containsKey(targetGroup)) groups[targetGroup] = mutableListOf()
        val source = groups[sourceGroup] ?: return false
        val target = groups[targetGroup] ?: return false
        val fav = source.find { it.name == favName } ?: return false
        if (target.any { it.name == favName }) return false
        source.remove(fav)
        target.add(newIndex.coerceIn(0, target.size), fav)
        val wasStarred = starredFavs.remove(sourceGroup to favName)
        if (wasStarred) {
            starredFavs.add(targetGroup to favName)
            // The order spans groups, so a cross-group move keeps the entry where it
            // is and only changes the group it is reported under.
            val index = starredOrderList.indexOfFirst {
                it.first == sourceGroup && it.second == favName
            }
            if (index >= 0) starredOrderList[index] = targetGroup to favName
        }
        refreshState()
        return true
    }

    /** Mirrors the repository contract: an unknown group fails, the index is clamped. */
    suspend fun moveGroup(groupName: String, newIndex: Int): Boolean {
        moveGroupCalls.add(groupName to newIndex)
        moveGroupGate?.await()
        if (!moveGroupSucceeds) return false
        if (!groups.containsKey(groupName)) return false
        val order = groups.keys.toMutableList()
        order.remove(groupName)
        order.add(newIndex.coerceIn(0, order.size), groupName)
        val reordered = order.associateWith { groups.getValue(it) }
        groups.clear()
        groups.putAll(reordered)
        refreshState()
        return true
    }

    suspend fun deleteFavorite(groupName: String, favName: String): Boolean {
        val group = groups[groupName] ?: return false
        val removed = group.removeAll { it.name == favName }
        if (removed) {
            starredFavs.remove(groupName to favName)
            starredOrderList.removeIf { it.first == groupName && it.second == favName }
            refreshState()
        }
        return removed
    }

    suspend fun renameFavorite(groupName: String, oldName: String, newName: String): Boolean {
        val group = groups[groupName] ?: return false
        val fav = group.find { it.name == oldName } ?: return false
        if (group.any { it.name == newName }) return false
        fav.name = newName
        starredFavs.removeIf { it.first == groupName && it.second == oldName }
        starredOrderList.replaceAll { entry ->
            if (entry.first == groupName && entry.second == oldName) groupName to newName else entry
        }
        refreshState()
        return true
    }

    suspend fun renameGroup(oldName: String, newName: String): Boolean {
        if (!groups.containsKey(oldName) || groups.containsKey(newName)) return false
        // The group keeps its position — only the name changes (native
        // `FavoriteLocationService::RenameGroup`); a remove+reinsert would move it to
        // the end and silently break the stored order (spec `group-ordering`).
        val renamed = groups.entries.associateTo(LinkedHashMap()) { (name, list) ->
            if (name == oldName) newName to list else name to list
        }
        groups.clear()
        groups.putAll(renamed)
        groupColors[newName] = groupColors.remove(oldName) ?: ""
        starredFavs.removeIf { it.first == oldName }
        starredOrderList.replaceAll { entry ->
            if (entry.first == oldName) newName to entry.second else entry
        }
        refreshState()
        return true
    }

    suspend fun setGroupColor(groupName: String, colorHex: String?): Boolean {
        if (!groups.containsKey(groupName)) return false
        if (colorHex != null) {
            groupColors[groupName] = colorHex
        } else {
            groupColors.remove(groupName)
        }
        refreshState()
        return true
    }

    fun getGroupColor(groupName: String): String? = groupColors[groupName]

    suspend fun setFavoriteStarred(groupName: String, favName: String, starred: Boolean): Boolean {
        val group = groups[groupName] ?: return false
        if (group.none { it.name == favName }) return false
        if (starred) {
            starredFavs.add(groupName to favName)
            if (starredOrderList.none { it.first == groupName && it.second == favName }) {
                starredOrderList.add(groupName to favName)
            }
        } else {
            starredFavs.remove(groupName to favName)
            starredOrderList.removeIf { it.first == groupName && it.second == favName }
        }
        refreshState()
        return true
    }

    fun isFavoriteStarred(groupName: String, favName: String): Boolean =
        starredFavs.contains(groupName to favName)

    /** Number of [moveStarredFavorite] invocations. */
    var moveStarredFavoriteCalls = 0

    /** When set, [moveStarredFavorite] waits for it — used to exercise the in-flight guard. */
    var moveStarredFavoriteGate: CompletableDeferred<Unit>? = null

    /** When false, [moveStarredFavorite] reports failure without changing the order. */
    var moveStarredFavoriteSucceeds = true

    /**
     * Mirrors the repository contract for a starred reorder: the target index is
     * clamped over the order after the entry was removed, and an unknown entry or a
     * favorite that is not starred fails with the order untouched.
     */
    suspend fun moveStarredFavorite(groupName: String, favName: String, newIndex: Int): Boolean {
        moveStarredFavoriteCalls++
        moveStarredFavoriteGate?.await()
        if (!moveStarredFavoriteSucceeds) return false
        val currentIndex = starredOrderList.indexOfFirst {
            it.first == groupName && it.second == favName
        }
        if (currentIndex < 0) return false
        val moved = starredOrderList.removeAt(currentIndex)
        starredOrderList.add(newIndex.coerceIn(0, starredOrderList.size), moved)
        refreshState()
        return true
    }

    private fun refreshState() {
        // Fresh FavoriteLocation objects per refresh, like the JNI bridge (which
        // reconstructs them from the native store). A StateFlow drops an emission
        // whose value equals the current one, and Map equality ignores order — so
        // without the copies a group reorder (same keys, same favorites, new
        // sequence) would never reach the ViewModel's collector.
        _favorites.value = groups.mapValues { (_, favs) ->
            favs.map { fav ->
                FavoriteLocation(fav.name, fav.lat, fav.lon).also { copy ->
                    copy.attributes.putAll(fav.attributes)
                }
            }
        }
        _groupOrder.value = groups.keys.toList()
        // The starred order is published from its own list: the entry sequence is not a
        // property of the group map, and a star change must not reorder anything else.
        _starredOrder.value = starredOrderList.mapNotNull { (groupName, favName) ->
            val fav = _favorites.value[groupName]?.firstOrNull { it.name == favName }
                ?: return@mapNotNull null
            StarredFavoriteLocation(groupName, fav)
        }
    }
}
