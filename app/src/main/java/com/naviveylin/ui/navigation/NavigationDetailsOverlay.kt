package com.naviveylin.ui.navigation

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Close
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import com.naviveylin.R
import com.naviveylin.core.guidance.distanceUsesKilometers
import com.naviveylin.core.guidance.formatDistanceNumber
import com.naviveylin.core.guidance.formatStepDurationText
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.framstag.libosmscout.client.CurrentRoadInfo
import com.framstag.libosmscout.client.RouteStep
import com.naviveylin.core.guidance.ManoeuvreLabels
import com.naviveylin.core.guidance.manoeuvreFromStep
import com.naviveylin.core.platform.stringResolver
import com.naviveylin.feature.navigation.currentRoadText

/**
 * Full-screen expansion of the routing status card during active navigation.
 * Keeps the status content (current road name + stats) and shows the route
 * description list, styled like the route details view, with the current
 * navigation step highlighted and shown at the top of the list.
 */
@Composable
fun NavigationDetailsOverlay(
    steps: List<RouteStep>,
    currentStepIndex: Int,
    currentRoadInfo: CurrentRoadInfo? = null,
    remainingDistance: Double,
    etaMillis: Long,
    /**
     * The same two progress percents the routing status card carries, so the expanded view shows
     * the same rings (spec: navigation-status-details — The same rings on every host of the row).
     */
    distanceProgressPercent: Int? = null,
    timeProgressPercent: Int? = null,
    onStopNavigation: () -> Unit,
    onDismiss: () -> Unit
) {
    // System back dismisses the details view.
    BackHandler {
        onDismiss()
    }

    // Open with the current step as the first visible item; re-scroll as the
    // user progresses so the current step stays at the top.
    val context = LocalContext.current
    val resolver = remember(context) { context.stringResolver() }
    val listState = rememberLazyListState(initialFirstVisibleItemIndex = currentStepIndex)
    LaunchedEffect(currentStepIndex) {
        if (currentStepIndex in steps.indices) {
            listState.animateScrollToItem(currentStepIndex)
        }
    }

    Surface(
        modifier = Modifier
            .fillMaxSize()
            .statusBarsPadding()
            .navigationBarsPadding(),
        color = MaterialTheme.colorScheme.surface,
        tonalElevation = 6.dp,
        shadowElevation = 8.dp
    ) {
        Column(modifier = Modifier.fillMaxSize()) {
            // Header
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp, vertical = 8.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(stringResource(R.string.navigation), style = MaterialTheme.typography.titleLarge)
                IconButton(onClick = onDismiss) {
                    Icon(Icons.Default.Close, contentDescription = stringResource(R.string.close))
                }
            }

            // Status content: current road name + stats
            Text(
                text = currentRoadText(currentRoadInfo, stringResource(R.string.road_offroad)),
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Medium,
                textAlign = TextAlign.Center,
                color = if (currentRoadInfo != null && currentRoadInfo.hasInfo())
                    MaterialTheme.colorScheme.onSurface
                else
                    MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 12.dp, vertical = 4.dp)
            )
            NavigationStatsRow(
                remainingDistance = remainingDistance,
                etaMillis = etaMillis,
                distanceProgressPercent = distanceProgressPercent,
                timeProgressPercent = timeProgressPercent,
                onStopNavigation = onStopNavigation
            )

            Spacer(Modifier.height(8.dp))
            HorizontalDivider(
                Modifier.padding(horizontal = 16.dp),
                color = MaterialTheme.colorScheme.outlineVariant
            )
            Spacer(Modifier.height(4.dp))

            // Route description list
            LazyColumn(
                state = listState,
                modifier = Modifier.fillMaxSize()
            ) {
                itemsIndexed(steps) { index, step ->
                    val isActive = index == currentStepIndex
                    val bg = if (isActive) {
                        Modifier.background(
                            MaterialTheme.colorScheme.primaryContainer,
                            RoundedCornerShape(8.dp)
                        )
                    } else Modifier

                    Column(
                        modifier = bg
                            .fillMaxWidth()
                            .padding(vertical = 10.dp, horizontal = 12.dp)
                    ) {
                        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.Top) {
                            NavigationArrow(
                                symbol = navSymbolForStep(step),
                                size = 28.dp,
                                color = MaterialTheme.colorScheme.onSurface
                            )
                            Column(
                                modifier = Modifier.width(80.dp),
                                horizontalAlignment = Alignment.End
                            ) {
                                // Both values are the step's own segment (spec: navigation-status-details
                                // — Route description list): the leg leading to its manoeuvre, from the
                                // bridge's per-instruction leg distance and leg time. `distanceTo` is not
                                // shown here - in this list it is the distance from the route start, and a
                                // route-start distance next to a leg time is not a pair.
                                if (step.legDistance > 0.0) {
                                    Text(
                                        stringResource(
                                            if (distanceUsesKilometers(step.legDistance)) R.string.distance_unit_km
                                            else R.string.distance_unit_m,
                                            formatDistanceNumber(step.legDistance)
                                        ),
                                        style = MaterialTheme.typography.titleMedium,
                                        fontWeight = FontWeight.Bold,
                                        color = MaterialTheme.colorScheme.primary
                                    )
                                }
                                val segmentTime = formatStepDurationText(step.legTime)
                                if (segmentTime.isNotEmpty()) {
                                    Text(
                                        segmentTime,
                                        style = MaterialTheme.typography.bodySmall,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant
                                    )
                                }
                            }
                            Spacer(Modifier.width(8.dp))
                            Text(
                                ManoeuvreLabels.description(resolver, manoeuvreFromStep(step)),
                                style = MaterialTheme.typography.bodyMedium,
                                fontWeight = if (isActive) FontWeight.Bold else FontWeight.Normal,
                                modifier = Modifier
                                    .weight(1f)
                                    .testTag(if (isActive) "activeStep" else "step")
                            )
                        }
                    }
                    HorizontalDivider(
                        Modifier.padding(horizontal = 12.dp),
                        color = MaterialTheme.colorScheme.outlineVariant
                    )
                }
            }
        }
    }
}
