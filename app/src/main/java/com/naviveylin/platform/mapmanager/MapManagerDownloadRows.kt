package com.naviveylin.platform.mapmanager

import com.naviveylin.feature.mapmanager.DownloadState
import com.naviveylin.feature.mapmanager.MapEntryState
import com.naviveylin.feature.mapmanager.UpdateTransferState
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.expandVertically
import androidx.compose.animation.shrinkVertically
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.KeyboardArrowDown
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material3.Button
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.framstag.libosmscout.client.AvailableMapEntry
import com.naviveylin.R
@Composable
internal fun ActiveDownloadsSection(
downloads: List<MapEntryState>,
progressMap: Map<String, Int>,
onCancel: (MapEntryState) -> Unit,
onDismissError: (MapEntryState) -> Unit,
basemapDownloading: Boolean = false,
basemapProgress: Int = 0,
onCancelBasemap: () -> Unit = {},
updateTransfers: Map<String, UpdateTransferState> = emptyMap(),
updateLabels: Map<String, String> = emptyMap(),
onCancelUpdate: (String) -> Unit = {}
) {
var expanded by remember { mutableStateOf(true) }
// Running transfers are mirrored on the installed row and in the updates row as well as here (spec
// `map-updates` — "An installed map row reflects its available update and transfer").
val running = updateTransfers.filterValues { it is UpdateTransferState.Transferring }

Column(modifier = Modifier.fillMaxWidth().padding(vertical = 8.dp)) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clickable { expanded = !expanded }
            .padding(vertical = 4.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(
            text = pluralStringResource(
                R.plurals.active_downloads,
                downloads.size + (if (basemapDownloading) 1 else 0) + running.size,
                downloads.size + (if (basemapDownloading) 1 else 0) + running.size
            ),
            style = MaterialTheme.typography.titleSmall,
            fontWeight = FontWeight.Bold
        )
        Spacer(modifier = Modifier.weight(1f))
        Icon(
            imageVector = if (expanded) Icons.Default.KeyboardArrowDown else Icons.AutoMirrored.Filled.KeyboardArrowRight,
            contentDescription = if (expanded) stringResource(R.string.collapse) else stringResource(R.string.expand)
        )
    }

    AnimatedVisibility(
        visible = expanded,
        enter = expandVertically(),
        exit = shrinkVertically()
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            for (dl in downloads) {
                key(dl.entry.name) {
                    ActiveDownloadRow(
                        dl = dl,
                        progress = progressMap[dl.entry.name] ?: dl.progress,
                        onCancel = { onCancel(dl) },
                        onDismissError = { onDismissError(dl) }
                    )
                }
            }
            if (basemapDownloading) {
                key("basemap-download") {
                    BasemapDownloadRow(
                        progress = basemapProgress,
                        onCancel = onCancelBasemap
                    )
                }
            }
            for ((directoryName, transfer) in running) {
                key("update-$directoryName") {
                    UpdateDownloadRow(
                        directoryName = directoryName,
                        label = updateLabels[directoryName] ?: directoryName,
                        progress = (transfer as UpdateTransferState.Transferring).progress,
                        onCancel = { onCancelUpdate(directoryName) }
                    )
                }
            }
        }
    }

    HorizontalDivider(modifier = Modifier.padding(vertical = 4.dp))
}
}
@Composable
internal fun BasemapDownloadRow(
progress: Int,
onCancel: () -> Unit
) {
DownloadProgressRow(
    label = stringResource(R.string.world_basemap),
    progress = progress,
    onCancel = onCancel
)
}
/**
 * One running update transfer, shown where the other downloads are.
 *
 * Labels the row with the localized map name while the test tag keeps the installation's directory name,
 * which is what an update replaces and what its staged transfer belongs to (spec `map-updates` — "An
 * installed map row reflects its available update and transfer").
 */
@Composable
internal fun UpdateDownloadRow(
directoryName: String,
label: String = directoryName,
progress: Int,
onCancel: () -> Unit
) {
DownloadProgressRow(
    label = label,
    progress = progress,
    onCancel = onCancel,
    modifier = Modifier.testTag("update-download-$directoryName")
)
}
@Composable
internal fun DownloadProgressRow(
label: String,
progress: Int,
onCancel: () -> Unit,
modifier: Modifier = Modifier
) {
Column(modifier = modifier.fillMaxWidth()) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(
            text = label,
            style = MaterialTheme.typography.bodyMedium,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
            modifier = Modifier.weight(1f)
        )
        Text(
            text = "$progress%",
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant
        )
    }
    Row(
        modifier = Modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        LinearProgressIndicator(
            progress = { progress / 100f },
            modifier = Modifier.weight(1f).height(6.dp)
        )
        TextButton(onClick = onCancel) {
            Text(stringResource(R.string.cancel), style = MaterialTheme.typography.labelSmall)
        }
    }
}
}
@Composable
internal fun ActiveDownloadRow(
dl: MapEntryState,
progress: Int,
onCancel: () -> Unit,
onDismissError: () -> Unit
) {
val isError = dl.downloadState == DownloadState.Error
Column(modifier = Modifier.fillMaxWidth()) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(
            text = dl.entry.name,
            style = MaterialTheme.typography.bodyMedium,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
            modifier = Modifier.weight(1f)
        )
        if (!isError) {
            Text(
                text = dl.statusText,
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
        }
    }
    if (isError) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Text(
                text = dl.statusText,
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.error,
                modifier = Modifier.weight(1f)
            )
            TextButton(onClick = onDismissError) {
                Text(stringResource(R.string.ok), style = MaterialTheme.typography.labelSmall)
            }
        }
    } else {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            LinearProgressIndicator(
                progress = { progress / 100f },
                modifier = Modifier.weight(1f).height(6.dp)
            )
            TextButton(onClick = onCancel) {
                Text(stringResource(R.string.cancel), style = MaterialTheme.typography.labelSmall)
            }
        }
    }
}
}
/**
 * The status line of an available row that is not installed: for a repository leaf, what the probe of
 * its own version slot found (spec `map-repository-source` — "Leaf published for another database
 * version").
 */
@Composable
internal fun leafStatusText(entry: AvailableMapEntry, state: LeafMetadataState?): String? = when (state) {
null -> null
LeafMetadataState.Probing -> stringResource(R.string.leaf_metadata_probing)
is LeafMetadataState.Loaded ->
    // The size is the entry's own (shown above this line); the version is what the metadata adds.
    stringResource(R.string.leaf_map_version, state.metadata.typeConfigVersion)
is LeafMetadataState.NotPublished ->
    stringResource(R.string.leaf_not_published, state.databaseFormatVersion)
is LeafMetadataState.Failed -> stringResource(R.string.leaf_metadata_failed)
}
