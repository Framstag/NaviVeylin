package com.naviveylin.platform.mapmanager

import com.naviveylin.feature.mapmanager.MapEntryState
import com.naviveylin.feature.mapmanager.UpdateTransferState
import com.framstag.libosmscout.client.AvailableMapEntry
import com.naviveylin.core.mapsource.port.DatabaseMetadata
import com.naviveylin.core.mapsource.port.MapSource
import com.naviveylin.core.mapsource.port.MapSourceRecord
import com.naviveylin.core.mapsource.port.RepositoryFailure
import com.naviveylin.core.mapsource.port.RepositoryUrlPlanner
import com.naviveylin.mapsource.MapSourceSwitchPlan
import com.naviveylin.R
import kotlinx.coroutines.flow.update
import java.nio.file.Path
import java.nio.file.Paths

/** What the repository URL test action found. */
sealed interface SourceTestOutcome {

    /** The URL serves a region index with [regionCount] top-level regions and [leafCount] leaves. */
    data class Success(
        val url: String,
        val regionCount: Int,
        val leafCount: Int
    ) : SourceTestOutcome

    /** The URL does not serve a usable region index; [failure] says why and [url] names what was asked. */
    data class Failure(val url: String, val failure: RepositoryFailure) : SourceTestOutcome
}

/** What is known about a repository leaf's database metadata. */
sealed interface LeafMetadataState {

    /** The metadata is being read. */
    data object Probing : LeafMetadataState

    /** The metadata was read. */
    data class Loaded(val metadata: DatabaseMetadata) : LeafMetadataState

    /** The leaf publishes no database for this app's database format version. */
    data class NotPublished(val databaseFormatVersion: Int) : LeafMetadataState

    /** The probe failed; [failure] says why. */
    data class Failed(val failure: RepositoryFailure) : LeafMetadataState
}

/** Top-level state for the MapManagerScreen. */
data class MapManagerUiState(
    val availableEntries: List<AvailableMapEntry> = emptyList(),
    val activeDownloads: List<MapEntryState> = emptyList(),
    val installedMapPaths: Set<String> = emptySet(),
    /**
     * Which source installed each installed map directory, keyed by directory path. An unmarked
     * directory is attributed to the built-in provider (spec `map-download-ui` — "Installed maps name
     * their source").
     */
    val installedSources: Map<String, MapSourceRecord> = emptyMap(),
    /**
     * How many declared map types each installed map's data lacks, keyed by directory path.
     *
     * A directory the map does not name carries every declared name, or could not be judged — an
     * unreadable `types.dat` and a foreign format version are never a shortfall (spec `map-updates`
     * — "An installed database that predates the shipped stylesheet is reported").
     */
    val installedTypeShortfalls: Map<String, Int> = emptyMap(),
    /** The sources the selector offers, the built-in provider first. */
    val sources: List<MapSource> = emptyList(),
    /** The active source. */
    val activeSource: MapSource = MapSource.BuiltInProvider,
    /** The repository base URL as the user has it in the field. */
    val repositoryUrlDraft: String = "",
    /**
     * True once the user reached for the repository source while it had no URL yet: the URL field is
     * revealed so it can be entered and tested before the switch runs (spec `map-source-selection` —
     * "Base URL of the repository source is validated before use").
     */
    val repositoryUrlRevealed: Boolean = false,
    /** The last test action's outcome, or null when none ran since the URL changed. */
    val sourceTestOutcome: SourceTestOutcome? = null,
    /** True while a test action is in flight. */
    val isTestingSource: Boolean = false,
    /** A source switch waiting for confirmation, with what it would delete. */
    val pendingSourceSwitch: MapSourceSwitchPlan? = null,
    /** The source a confirmed switch would activate. */
    val pendingSourceTarget: MapSource? = null,
    /** The active repository's leaves, in index order. */
    val repositoryLeaves: List<AvailableMapEntry> = emptyList(),
    /**
     * Localized names of the active repository's region nodes, keyed by their identifier path
     * (`europe/germany`). The tree builder labels a group row from its path segment, which for a
     * repository is an identifier — this map supplies the index's name for it instead (spec
     * `map-repository-source` — "Tree rendered with localized names").
     */
    val repositoryRegionLabels: Map<String, String> = emptyMap(),
    /** What is known about each repository leaf's metadata, keyed by its identifier path. */
    val leafMetadata: Map<String, LeafMetadataState> = emptyMap(),
    val downloadingNames: Set<String> = emptySet(),
    val progressMap: Map<String, Int> = emptyMap(),
    /**
     * The update transfers of this screen, keyed by the installation's directory name. Only the transfer's
     * own state is here; its progress is shown in the active-downloads section, like the basemap's
     * (spec `map-updates` — "Updating every listed item is a queue").
     */
    val updateTransfers: Map<String, UpdateTransferState> = emptyMap(),
    /** True while the update queue runs, so its actions are not taken twice. */
    val isUpdating: Boolean = false,
    val isLoading: Boolean = false,
    val error: String? = null
) {

    /**
     * The plain-HTTP URL the map manager must mark as unencrypted, or null when there is none (spec
     * `map-source-selection` — "An unencrypted repository source is marked as such").
     *
     * The field's value while it holds one, because that is the URL the user is working with right
     * now; otherwise the active repository source's, so a source selected earlier is still marked when
     * the field has been cleared. Derived rather than stored: a stored copy would go stale on the next
     * keystroke.
     */
    val unencryptedUrl: String?
        get() {
            val draft = RepositoryUrlPlanner.normaliseBaseUrl(repositoryUrlDraft)
            val candidate = when {
                draft.isNotBlank() -> draft
                activeSource.isRepository -> RepositoryUrlPlanner.normaliseBaseUrl(activeSource.baseUrl)
                else -> ""
            }
            return candidate.takeIf { it.isNotBlank() && RepositoryUrlPlanner.isUnencrypted(it) }
        }
}
