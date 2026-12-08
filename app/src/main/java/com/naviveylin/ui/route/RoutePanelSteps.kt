package com.naviveylin.ui.route

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowLeft
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.Close
import androidx.compose.material3.Button
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.naviveylin.R
import com.naviveylin.core.guidance.distanceUsesKilometers
import com.naviveylin.core.guidance.formatDistanceNumber
import com.naviveylin.core.guidance.formatStepDurationText

/**
 * The phone's step selector (spec: `route-analysis` — Step navigator; design D10): the
 * analysed step's instruction, distance and duration, where it sits in the route, and the
 * two controls that move the selection. Pinned to the card's bottom edge, so the map above
 * keeps showing the route while the selection moves the camera (never a full-height list).
 */
@Composable
internal fun StepNavigator(
    steps: List<RouteStepDisplay>,
    analysedIndex: Int?,
    onPrevious: () -> Unit,
    onNext: () -> Unit,
    onStepNameClick: () -> Unit,
    onEndSession: () -> Unit
) {
    val count = steps.size
    if (count == 0) return
    // The route always has a current step (the first one after a calculation), so the
    // indicator always names one (owner finding, 2026-10-03: "– / n" before the first paging
    // was wrong).
    val index = (analysedIndex ?: 0).coerceIn(0, count - 1)
    val step = steps.getOrNull(index)
    Column(modifier = Modifier.fillMaxWidth()) {
        HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant)
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 8.dp, vertical = 4.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            IconButton(
                onClick = onPrevious,
                enabled = index > 0,
                modifier = Modifier.testTag("routeStepPrevious")
            ) {
                Icon(
                    imageVector = Icons.AutoMirrored.Filled.KeyboardArrowLeft,
                    contentDescription = stringResource(R.string.route_step_previous)
                )
            }
            // The step name is the way back to the list (owner directive: in MIN a tap on the
            // step name shows the list again).
            Column(
                modifier = Modifier
                    .weight(1f)
                    .clickable { onStepNameClick() }
                    .testTag("analysedStepName")
            ) {
                Text(
                    text = step?.instruction ?: stringResource(R.string.route_step_none),
                    style = MaterialTheme.typography.titleSmall,
                    maxLines = 2,
                    overflow = TextOverflow.Ellipsis,
                    modifier = Modifier.testTag("analysedStepText")
                )
                val detail = listOfNotNull(
                    step?.takeIf { it.distanceMeters > 0.0 }?.let { stepWithValues ->
                        stringResource(
                            if (distanceUsesKilometers(stepWithValues.distanceMeters))
                                R.string.distance_unit_km
                            else R.string.distance_unit_m,
                            formatDistanceNumber(stepWithValues.distanceMeters)
                        )
                    },
                    step?.let { formatStepDurationText(it.durationSeconds) }?.takeIf { it.isNotEmpty() }
                ).joinToString(" · ")
                if (detail.isNotEmpty()) {
                    Text(
                        text = detail,
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
                Text(
                    // The indicator agrees with the current step, which always exists.
                    text = stringResource(R.string.route_step_progress, index + 1, count),
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.testTag("analysedStepProgress")
                )
            }
            IconButton(
                onClick = onNext,
                enabled = index < count - 1,
                modifier = Modifier.testTag("routeStepNext")
            ) {
                Icon(
                    imageVector = Icons.AutoMirrored.Filled.KeyboardArrowRight,
                    contentDescription = stringResource(R.string.route_step_next)
                )
            }
            // MIN is the analysis view and carries no header, so its exit lives here: the
            // explicit End action the session owes the user (spec: route-planning-session —
            // "the user starts navigation or ends the session", and the exits are Cancel, the
            // system back gesture or an explicit End action). Without it the only way out of a
            // minimised analysis was to open the list again (owner finding, 2026-10-03).
            IconButton(
                onClick = onEndSession,
                modifier = Modifier.testTag("routeEndSessionCompact")
            ) {
                Icon(
                    imageVector = Icons.Default.Close,
                    contentDescription = stringResource(R.string.route_end_session)
                )
            }
        }
    }
}

/**
 * The stopped state's actions (spec: `route-planning-session` — Grace period after navigation is
 * stopped): Restart resumes navigation on the route the session still holds, End ends the session
 * immediately and clears the route. They stand in for the planning actions for as long as the
 * grace runs, in both phone anchors and in the docked panel.
 */
/**
 * The read-only review's Stop action — the session's way out of the navigation it reviews
 * (spec: `route-planning-session` — Reviewing a route during navigation is read-only: Stop
 * Navigation SHALL be offered). One composable for both phone frames (the MAX action band and the
 * compact strip), so the two anchors cannot drift apart.
 */
@Composable
internal fun ReviewStopAction(
    onStopNavigation: () -> Unit,
    modifier: Modifier = Modifier
) {
    Button(
        onClick = onStopNavigation,
        modifier = modifier
            .fillMaxWidth()
            .testTag("stopNavigationReview")
    ) {
        Text(stringResource(R.string.stop_navigation))
    }
}

@Composable
internal fun StoppedActions(
    onRestartNavigation: () -> Unit,
    onEndSession: () -> Unit,
    modifier: Modifier = Modifier
) {
    Row(
        modifier = modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        Button(
            onClick = onRestartNavigation,
            modifier = Modifier
                .weight(1f)
                .testTag("restartNavigation")
        ) {
            Text(stringResource(R.string.restart_navigation))
        }
        OutlinedButton(
            onClick = onEndSession,
            modifier = Modifier
                .weight(1f)
                .testTag("routeEndSessionStopped")
        ) {
            Text(stringResource(R.string.route_end_session))
        }
    }
}
