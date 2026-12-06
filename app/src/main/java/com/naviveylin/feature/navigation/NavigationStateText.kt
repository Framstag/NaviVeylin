package com.naviveylin.feature.navigation

import com.framstag.libosmscout.client.CurrentRoadInfo

/**
 * The values the navigation overlays word and draw, kept out of the Compose package so
 * `ui.navigation` reaches its feature (`package-structure` — a platform package mirrors a feature
 * it reaches; item #1059).
 */

/**
 * Current road name text ("ref name", or the caller's off-road label), shared with the
 * expanded details view. The off-road wording is a resource owned by the surface that
 * renders it (spec: i18n-l10n — All user-facing text is translatable).
 */
internal fun currentRoadText(currentRoadInfo: CurrentRoadInfo?, offroadLabel: String): String {
    return when {
        currentRoadInfo != null && currentRoadInfo.hasInfo() -> {
            listOfNotNull(
                currentRoadInfo.ref.takeIf { it.isNotEmpty() },
                currentRoadInfo.name.takeIf { it.isNotEmpty() }
            ).joinToString(" ")
        }
        else -> offroadLabel
    }
}

/**
 * Time left to the arrival, worded for the status row and the notification
 * (spec: `navigation-status-details` — Remaining time reads in hours and minutes).
 */
internal fun formatRemainingTime(etaMillis: Long): String {
    if (etaMillis <= 0) return "--"
    val remaining = etaMillis - System.currentTimeMillis()
    if (remaining <= 0) return "0 min"
    val totalMinutes = remaining / 60000
    val hours = totalMinutes / 60
    val minutes = totalMinutes % 60
    return if (hours > 0) "${hours}h ${minutes}min" else "${minutes} min"
}

/**
 * The value arc's sweep in degrees for [percent]: the completed fraction of that value's own
 * dimension, from 0 (nothing done) to 360 (arrived). The percent is clamped to the valid
 * 0-100 range before it is scaled, so a caller cannot draw past the ring
 * (spec: navigation-status-details — Progress values clamped to valid range).
 */
internal fun ringSweepDegrees(percent: Int): Float = percent.coerceIn(0, 100) * 3.6f