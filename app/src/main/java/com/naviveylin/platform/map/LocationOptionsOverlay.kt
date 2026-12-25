package com.naviveylin.platform.map

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilledTonalIconButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButtonDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.RadioButton
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.dp
import com.naviveylin.R
import com.naviveylin.mapstate.MapMode
import com.naviveylin.mapstate.onSetFreeFormOrientation
import com.naviveylin.mapstate.onSetNavOrientation
import com.naviveylin.mapstate.onToggleAutoZoom

/**
 * What the quick sheet renders: the current mode's live controls and the writers for them.
 *
 * The sheet is bounded to the controls the map's own state reads on every frame — auto-zoom and
 * the orientation choice — so every other setting belongs to the settings surface behind the
 * entry row (spec: `settings-surface` — "The quick sheet holds only the current mode's live
 * controls").
 */
class QuickSheetState(
    val mode: MapMode,
    val freeFormNorthUp: Boolean = true,
    val onSetFreeFormOrientation: (Boolean) -> Unit = {},
    val navNorthUp: Boolean = false,
    val onSetNavOrientation: (Boolean) -> Unit = {},
    val autoZoomEnabled: Boolean = true,
    val onToggleAutoZoom: (Boolean) -> Unit = {}
)

/**
 * Location options button that opens a full-width Material 3 bottom sheet for
 * toggling map behaviour. The sheet shows a header naming the current map
 * state (Browse / Free drive / Navigation) and that state's live options only —
 * mode switching is performed exclusively through the right-column mode
 * toggle button, never from config (spec: location-options-ui).
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun LocationOptionsOverlay(
    state: QuickSheetState = QuickSheetState(mode = MapMode.BROWSE),
    /**
     * The quick sheet's last row: close this sheet and open the settings surface at its root
     * (spec: `settings-surface` — "The sheet's entry row opens the surface"). Both steps are one
     * callback, so a host cannot open the surface with the sheet still under it.
     */
    onOpenSettings: () -> Unit = {},
    modifier: Modifier = Modifier
) {
    var showSheet by remember { mutableStateOf(false) }
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)

    Column(modifier = modifier) {
        FilledTonalIconButton(
            onClick = { showSheet = true },
            modifier = Modifier
                .size(48.dp)
                .shadow(3.dp, RoundedCornerShape(16.dp)),
            colors = IconButtonDefaults.filledIconButtonColors(
                containerColor = MaterialTheme.colorScheme.surfaceContainerHigh
            )
        ) {
            Icon(
                imageVector = Icons.Default.Settings,
                contentDescription = stringResource(R.string.location_options),
                tint = if (state.mode != MapMode.BROWSE) {
                    MaterialTheme.colorScheme.primary
                } else {
                    MaterialTheme.colorScheme.onSurfaceVariant
                }
            )
        }
    }

    if (showSheet) {
        ModalBottomSheet(
            onDismissRequest = { showSheet = false },
            sheetState = sheetState
        ) {
            LocationOptionsSheetContent(
                state = state,
                // The sheet closes before the surface opens: the surface is a full-height overlay
                // inside this same screen, so leaving the sheet up would stack two settings
                // surfaces (spec: `settings-surface` — "Three entry points, one surface at a time").
                onOpenSettings = {
                    showSheet = false
                    onOpenSettings()
                }
            )
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun LocationOptionsSheetContent(
    state: QuickSheetState,
    onOpenSettings: () -> Unit
) {
    // FREE_DRIVE and NAVIGATION share the driving config (auto-zoom +
    // orientation); BROWSE has its own orientation only.
    val driving = state.mode == MapMode.FREE_DRIVE || state.mode == MapMode.NAVIGATION
    val currentNorthUp = if (driving) state.navNorthUp else state.freeFormNorthUp
    val onSetOrientation =
        if (driving) state.onSetNavOrientation else state.onSetFreeFormOrientation

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 24.dp)
            .padding(bottom = 32.dp)
            .verticalScroll(rememberScrollState())
    ) {
        // Mode header — names the current state; no mode switch here
        // (spec: location-options-ui — mode header without mode switch).
        Text(
            text = when (state.mode) {
                MapMode.BROWSE -> stringResource(R.string.mode_browse)
                MapMode.FREE_DRIVE -> stringResource(R.string.mode_free_drive)
                MapMode.NAVIGATION -> stringResource(R.string.mode_navigation)
            },
            style = MaterialTheme.typography.titleMedium,
            modifier = Modifier.padding(bottom = 8.dp)
        )

        if (driving) {
            // Driving section: auto-zoom + orientation (spec:
            // location-options-ui — auto-zoom visible in driving states).
            Row(
                verticalAlignment = Alignment.CenterVertically,
                modifier = Modifier
                    .fillMaxWidth()
                    .height(56.dp)
            ) {
                Text(
                    text = stringResource(R.string.auto_zoom),
                    style = MaterialTheme.typography.bodyLarge,
                    modifier = Modifier.weight(1f)
                )
                Spacer(modifier = Modifier.width(8.dp))
                Switch(
                    checked = state.autoZoomEnabled,
                    onCheckedChange = { enabled ->
                        state.onToggleAutoZoom(enabled)
                    }
                )
            }

            HorizontalDivider()

            Text(
                text = stringResource(R.string.orientation),
                style = MaterialTheme.typography.titleSmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.padding(top = 16.dp, bottom = 8.dp)
            )

            Column(modifier = Modifier.selectableGroup()) {
                OrientationOption(
                    label = stringResource(R.string.follow_direction),
                    selected = !currentNorthUp,
                    onClick = { onSetOrientation(false) }
                )
                OrientationOption(
                    label = stringResource(R.string.north_up),
                    selected = currentNorthUp,
                    onClick = { onSetOrientation(true) }
                )
            }
        } else {
            // Browse section: orientation only (spec: location-options-ui —
            // browse orientation controls).
            Text(
                text = stringResource(R.string.orientation),
                style = MaterialTheme.typography.titleSmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.padding(top = 16.dp, bottom = 8.dp)
            )

            Column(modifier = Modifier.selectableGroup()) {
                OrientationOption(
                    label = stringResource(R.string.north_up),
                    selected = currentNorthUp,
                    onClick = { onSetOrientation(true) }
                )
                OrientationOption(
                    label = stringResource(R.string.free_rotation),
                    selected = !currentNorthUp,
                    onClick = { onSetOrientation(false) }
                )
            }
        }

        // The entry row — the sheet's last row in every mode: the settings the map's own state does
        // not need live in the surface, never here (spec: `settings-surface` — "The quick sheet holds
        // only the current mode's live controls").
        HorizontalDivider(modifier = Modifier.padding(top = 8.dp))

        Row(
            verticalAlignment = Alignment.CenterVertically,
            modifier = Modifier
                .fillMaxWidth()
                .height(56.dp)
                .clickable { onOpenSettings() }
                .testTag("openSettingsSurfaceRow")
        ) {
            Text(
                text = stringResource(R.string.settings_open_surface),
                style = MaterialTheme.typography.bodyLarge,
                modifier = Modifier.weight(1f)
            )
            Spacer(modifier = Modifier.width(8.dp))
            Icon(
                imageVector = Icons.AutoMirrored.Filled.KeyboardArrowRight,
                contentDescription = null
            )
        }
    }
}

@Composable
private fun OrientationOption(
    label: String,
    selected: Boolean,
    onClick: () -> Unit
) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = Modifier
            .fillMaxWidth()
            .height(48.dp)
            .selectable(
                selected = selected,
                onClick = onClick,
                role = Role.RadioButton
            )
    ) {
        RadioButton(
            selected = selected,
            onClick = null // handled by selectable modifier
        )
        Spacer(modifier = Modifier.width(12.dp))
        Text(
            text = label,
            style = MaterialTheme.typography.bodyLarge
        )
    }
}
