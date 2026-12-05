package com.naviveylin.platform.mapmanager

import com.naviveylin.feature.mapmanager.BasemapAvailability

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.CloudDownload
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.Public
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.hilt.navigation.compose.hiltViewModel
import com.framstag.libosmscout.client.BasemapManager
import com.naviveylin.R

/**
 * World basemap section for the map manager screen: status, download/update,
 * delete, progress, and error handling (basemap-ui spec).
 */
@Composable
fun BasemapSection(
    viewModel: BasemapViewModel = hiltViewModel()
) {
    val state by viewModel.uiState.collectAsState()
    val runWithNotificationPermission = rememberNotificationPermissionLauncher()

    Column(modifier = Modifier.fillMaxWidth().padding(vertical = 8.dp)) {
        Row(
            modifier = Modifier.fillMaxWidth().padding(vertical = 4.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Icon(
                imageVector = Icons.Default.Public,
                contentDescription = null,
                tint = MaterialTheme.colorScheme.primary,
                modifier = Modifier.padding(end = 8.dp)
            )
            Text(
                text = stringResource(R.string.world_basemap),
                style = MaterialTheme.typography.titleSmall,
                fontWeight = FontWeight.Bold
            )
            Spacer(modifier = Modifier.weight(1f))
            if (state.isDownloading) {
                CircularProgressIndicator(
                    modifier = Modifier.width(18.dp).height(18.dp),
                    strokeWidth = 2.dp
                )
            }
        }

        when {
            state.isDownloading -> {
                // Download in progress: compact status line, full progress lives
                // in the active-downloads section (basemap-ui spec).
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Text(
                        text = stringResource(R.string.basemap_downloading),
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier.weight(1f)
                    )
                    TextButton(onClick = { viewModel.cancel() }) {
                        Text(stringResource(R.string.cancel), style = MaterialTheme.typography.labelSmall)
                    }
                }
            }

            state.error != null -> {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Text(
                        text = state.error.orEmpty(),
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.error,
                        modifier = Modifier.weight(1f)
                    )
                    TextButton(onClick = { viewModel.dismissError() }) {
                        Text(stringResource(R.string.ok), style = MaterialTheme.typography.labelSmall)
                    }
                }
            }

            state.installedInfo != null -> {
                // Installed: size/version + update/delete controls
                val installedInfo = state.installedInfo
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Icon(
                        imageVector = Icons.Default.CheckCircle,
                        contentDescription = stringResource(R.string.installed),
                        tint = MaterialTheme.colorScheme.primary,
                        modifier = Modifier.padding(end = 8.dp)
                    )
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            text = stringResource(R.string.installed_with_size, installedInfo!!.sizeHuman),
                            style = MaterialTheme.typography.bodyMedium
                        )
                        Text(
                            text = pluralStringResource(R.plurals.file_count, installedInfo!!.fileCount, installedInfo!!.fileCount),
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                        val outdated = state.outdatedFormat
                        if (outdated != null) {
                            // Installed but unreadable by this build: say so, and name the way out
                            // (spec `basemap-ui` — Report a basemap this build cannot read).
                            Text(
                                text = stringResource(
                                    R.string.basemap_outdated_format,
                                    outdated.installedVersion,
                                    outdated.expectedVersion
                                ),
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.error
                            )
                        }
                    }
                    if (state.updateAvailable) {
                        Button(onClick = { viewModel.update() }) {
                            Text(stringResource(R.string.update))
                        }
                    }
                    OutlinedButton(onClick = { viewModel.delete() }) {
                        Icon(
                            imageVector = Icons.Default.Delete,
                            contentDescription = stringResource(R.string.delete_basemap),
                            modifier = Modifier.width(16.dp).height(16.dp)
                        )
                        Text(stringResource(R.string.delete))
                    }
                }
            }

            state.availability == BasemapAvailability.Available -> {
                // Available on server, not installed: download (variant selection).
                // A repository source publishes one version slot, so it offers one download
                // control labelled with that version (spec `basemap-ui`).
                if (state.sourceIsRepository) {
                    val version = state.repositoryVersion
                    if (version != null) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Text(
                                text = stringResource(
                                    R.string.basemap_repository_version,
                                    version.typeConfigVersion
                                ),
                                style = MaterialTheme.typography.bodyMedium,
                                modifier = Modifier.weight(1f)
                            )
                            Button(onClick = {
                                runWithNotificationPermission {
                                    viewModel.downloadRepositoryBasemap(version)
                                }
                            }) {
                                Icon(
                                    imageVector = Icons.Default.CloudDownload,
                                    contentDescription = null,
                                    modifier = Modifier.width(16.dp).height(16.dp)
                                )
                                Text(stringResource(R.string.download_basemap))
                            }
                        }
                    }
                } else if (state.variants.size > 1) {
                    Text(
                        text = stringResource(R.string.basemap_variant_prompt),
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    state.variants.forEach { archive ->
                        Row(
                            modifier = Modifier.fillMaxWidth().padding(top = 4.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Text(
                                text = archive.label,
                                style = MaterialTheme.typography.bodyMedium,
                                modifier = Modifier.weight(1f)
                            )
                            Button(onClick = { runWithNotificationPermission { viewModel.download(archive) } }) {
                                Icon(
                                    imageVector = Icons.Default.CloudDownload,
                                    contentDescription = null,
                                    modifier = Modifier.width(16.dp).height(16.dp)
                                )
                                Text(stringResource(R.string.download))
                            }
                        }
                    }
                } else {
                    val archive = state.variants.firstOrNull()
                    if (archive != null) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Text(
                                text = archive.label,
                                style = MaterialTheme.typography.bodyMedium,
                                modifier = Modifier.weight(1f)
                            )
                            Button(onClick = { runWithNotificationPermission { viewModel.download(archive) } }) {
                                Icon(
                                    imageVector = Icons.Default.CloudDownload,
                                    contentDescription = null,
                                    modifier = Modifier.width(16.dp).height(16.dp)
                                )
                                Text(stringResource(R.string.download_basemap))
                            }
                        }
                    }
                }
            }

            state.availability == BasemapAvailability.Unavailable -> {
                // Optional: no error shown, just subtle status
                Text(
                    text = stringResource(R.string.basemap_unavailable),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        }

        HorizontalDivider(modifier = Modifier.padding(vertical = 4.dp))
    }
}
