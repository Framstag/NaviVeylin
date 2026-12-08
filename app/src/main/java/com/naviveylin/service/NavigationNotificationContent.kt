package com.naviveylin.service

import com.framstag.libosmscout.client.RouteStep
import com.framstag.libosmscout.client.TurnType
import com.naviveylin.core.guidance.ManoeuvreLabels
import com.naviveylin.core.guidance.exitOrdinal
import com.naviveylin.core.guidance.manoeuvreFromStep
import com.naviveylin.core.guidance.turnTypeFor
import com.naviveylin.core.runtime.FreeDrivingStatus
import com.naviveylin.core.guidance.NavigationState
import com.naviveylin.core.R
import com.naviveylin.core.guidance.StringResolver
import com.naviveylin.core.guidance.formatDistanceNumber
import com.naviveylin.core.guidance.distanceUsesKilometers
import com.naviveylin.feature.navigation.formatRemainingTime
import com.naviveylin.R as AppR
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.roundToInt

/**
 * Immutable notification content for the ongoing navigation/free-driving
 * notification, produced by [NavigationNotificationContentFormatter].
 *
 * @param title head line of the notification
 * @param contentText short text (collapsed shade row)
 * @param bigTextLines extra lines shown in the expanded notification
 * @param showStopAction whether a "stop" action is offered (navigation only)
 */
data class NavigationNotificationContent(
    val title: String,
    val contentText: String,
    val bigTextLines: List<String>,
    val showStopAction: Boolean
)

/**
 * Car-screen hint content (spec: auto-navigation-hints — "Car hint content"):
 * how the ongoing navigation notification is rendered on the car screen, where
 * the maneuver instruction leads and the destination name does not (the phone
 * notification keeps its destination-first roles).
 *
 * @param title primary car text — the maneuver instruction in the wording of
 *   the on-screen next-turn display, or the neutral fallback while no maneuver
 *   is known yet
 * @param text secondary car text — distance to the maneuver (to the
 *   destination while no maneuver is known) plus the arrival time
 * @param turnType turn type for the car large icon; null when no maneuver is
 *   known yet, in which case no large icon is offered
 * @param roundaboutExitNumber the maneuver's roundabout exit ordinal, 0 when it is
 *   not a roundabout exit — this surface takes a bitmap, so it cannot fall back on
 *   the host's own numbered roundabout and the number has to be drawn into the icon
 *   (spec: auto-navigation-hints - Car hint content)
 */
data class CarHintContent(
    val title: String,
    val text: String,
    val turnType: TurnType?,
    val roundaboutExitNumber: Int = 0
)

/**
 * One notification post: what the phone shade shows and what the car host renders
 * (spec: car-host-fault-isolation — Host interaction is diagnosable).
 */
data class NotificationPost(
    val content: NavigationNotificationContent,
    val hint: CarHintContent?
)

/**
 * Pure mapping from (driving mode + navigation state) to notification
 * content (spec: navigation-ongoing-notification — R3 navigation guidance
 * content, R5 free-driving content). No Android dependencies — unit-testable
 * without Robolectric. Reuses the app's existing display conventions
 * ([formatRemainingTime], current-road text, [formatDistanceNumber]).
 */
object NavigationNotificationContentFormatter {

    /** Arrival time placeholder when no ETA is known. */
    private const val ETA_UNKNOWN = "--:--"

    /**
     * Whether the host-visible notification content changed since [previous], i.e.
     * whether a re-post is justified (spec: car-host-fault-isolation — Bounded
     * host-facing traffic while not visible; design D5).
     *
     * Both parts are compared by value and both are already formatted to display
     * precision (rounded distance buckets, arrival to the minute, the current road,
     * the free-driving speed), so the ~1 Hz navigation-state stream does not re-post
     * for a position-only, speed-only or sub-bucket change — while a manoeuvre, road,
     * distance-bucket, remaining-distance or arrival change still does. A failed post
     * leaves the previous value in place, so the next emission retries it.
     */
    fun hostVisibleContentChanged(previous: NotificationPost?, current: NotificationPost): Boolean =
        previous != current

    /**
     * Format the content for [state] and driving mode.
     *
     * @param state live navigation state
     * @param freeDrivingActive true when a FREE_DRIVE mode is active
     *   (surface-independent shared flag); content only when not navigating
     * @param resolver localizes the notification's own text (spec: i18n-l10n —
     *   All user-facing text is translatable, Phone and Auto label parity: the
     *   neutral title is the same `:core` resource the car hint uses)
     * @param freeDrivingStatus the shared free-driving road/speed status (spec:
     *   `navigation-ongoing-notification` — Free-driving content comes from the
     *   free-driving status); null before the first fix
     * @param etaClock wall-clock formatter for the arrival time; injectable
     *   for tests, defaults to device-locale "HH:mm"
     */
    fun format(
        state: NavigationState,
        freeDrivingActive: Boolean,
        resolver: StringResolver,
        freeDrivingStatus: FreeDrivingStatus? = null,
        etaClock: (Long) -> String = ::formatEtaClock,
        locale: Locale = Locale.getDefault()
    ): NavigationNotificationContent {
        return if (state.isNavigating) {
            navigationContent(state, resolver, etaClock, locale)
        } else {
            freeDriveContent(freeDrivingActive, freeDrivingStatus, resolver)
        }
    }

    /**
     * Car-screen hint content while NAVIGATION mode is active (spec:
     * auto-navigation-hints — "Car hint content"). Null when navigation is not
     * active: free driving has no car surface, so the app offers the host no
     * turn-by-turn hint (spec: "No car surface for free driving").
     *
     * @param state live navigation state
     * @param resolver localizes the maneuver instruction exactly like the
     *   on-screen next-turn display
     * @param etaClock wall-clock formatter for the arrival time; injectable for
     *   tests, defaults to device-locale "HH:mm"
     */
    fun carHint(
        state: NavigationState,
        resolver: StringResolver,
        etaClock: (Long) -> String = ::formatEtaClock,
        locale: Locale = Locale.getDefault()
    ): CarHintContent? {
        if (!state.isNavigating) return null
        // Same step source as the phone path: the live step ahead when the engine emits one,
        // otherwise the frozen route list entry.
        val step = state.nextStep
            ?: state.steps.getOrNull(state.currentStepIndex)
        val eta = if (state.etaMillis > 0) etaClock(state.etaMillis) else ETA_UNKNOWN
        val distance = if (step != null) {
            // A step whose progress the engine has not published is unknown, never a zero.
            formatDistanceCompact(step.remainingDistance, locale)
        } else {
            // No step known: the route's remaining distance is the hint's best available value.
            formatDistanceCompact(state.remainingDistance, locale)
        }
        val manoeuvre = step?.let(::manoeuvreFromStep)
        val secondary = resolver.get(R.string.nav_hint_distance_eta, distance, eta)
        // The hint's primary text stays the manoeuvre alone. A motorway enter or change that carries
        // a signposted destination joins it to the secondary text, worded by the same `:core`
        // function the overlay and the car's instruction panel read, so the hint cannot drift from
        // them (spec: `auto-navigation-hints` — The car hint names the signposted destination).
        // Every other hint keeps exactly the text it shows today.
        val target = if (manoeuvre != null && ManoeuvreLabels.carriesDestination(manoeuvre)) {
            ManoeuvreLabels.leadsOnto(resolver, manoeuvre)
        } else {
            null
        }
        return CarHintContent(
            title = stepText(step, resolver),
            text = if (target.isNullOrBlank()) secondary else "$secondary · $target",
            turnType = step?.let(::turnTypeFor),
            roundaboutExitNumber = step?.exitOrdinal ?: 0
        )
    }

    /**
     * The manoeuvre in the wording of the on-screen next-turn display: the localized short
     * description of the step's own manoeuvre, and the neutral text while no manoeuvre is known.
     * The native layer publishes no text, so there is nothing to fall back to
     * (spec: `turn-instruction-localization`).
     */
    private fun stepText(step: RouteStep?, resolver: StringResolver): String {
        if (step == null) return resolver.get(R.string.nav_hint_neutral)
        return ManoeuvreLabels.short(resolver, manoeuvreFromStep(step))
            .takeIf { it.isNotBlank() }
            ?: resolver.get(R.string.nav_hint_neutral)
    }

    private fun navigationContent(
        state: NavigationState,
        resolver: StringResolver,
        etaClock: (Long) -> String,
        locale: Locale
    ): NavigationNotificationContent {
        val step = state.nextStep
        val manoeuvre = step?.let { ManoeuvreLabels.description(resolver, manoeuvreFromStep(it)) }
            .orEmpty()

        val title = state.destinationName?.takeIf { it.isNotBlank() }
            ?: resolver.get(R.string.nav_hint_neutral)

        val distanceToTurn = formatDistanceCompact(step?.remainingDistance, locale)
        val remainingDistance = formatDistanceCompact(state.remainingDistance, locale)
        val remainingTime = formatRemainingTime(state.etaMillis)
        val eta = if (state.etaMillis > 0) etaClock(state.etaMillis) else "--:--"
        val statsLine = "in $distanceToTurn · arrive $eta · $remainingTime · $remainingDistance"

        return NavigationNotificationContent(
            title = title,
            contentText = manoeuvre.ifBlank { statsLine },
            bigTextLines = listOf(manoeuvre, statsLine).filter { it.isNotBlank() },
            showStopAction = true
        )
    }

    private fun freeDriveContent(
        freeDrivingActive: Boolean,
        status: FreeDrivingStatus?,
        resolver: StringResolver
    ): NavigationNotificationContent {
        val freeDrivingTitle = resolver.get(AppR.string.navigation_notification_title_free_driving)
        if (!freeDrivingActive) {
            // No driving mode active — no content (the caller should not
            // render a notification at all; defensive here).
            return NavigationNotificationContent(
                title = freeDrivingTitle,
                contentText = "",
                bigTextLines = emptyList(),
                showStopAction = false
            )
        }
        if (status == null) {
            // No fix has been processed yet: the neutral title, no street and no
            // speed — a road from an earlier session must never show (spec:
            // `navigation-ongoing-notification` — No fix yet means no stale road).
            return NavigationNotificationContent(
                title = freeDrivingTitle,
                contentText = freeDrivingTitle,
                bigTextLines = emptyList(),
                showStopAction = false
            )
        }
        // A known fix with no road there reads as the off-road fallback; an
        // unknown speed is omitted, never an empty fragment or a stray separator
        // (spec: `navigation-ongoing-notification` — Unknown free-driving values
        // leave no empty fragment).
        val road = status.roadText ?: resolver.get(AppR.string.road_offroad)
        val speed = if (!status.speedKmH.isNaN()) {
            resolver.get(AppR.string.speed_unit_kmh, status.speedKmH.roundToInt())
        } else {
            null
        }
        return NavigationNotificationContent(
            title = freeDrivingTitle,
            contentText = listOfNotNull(road, speed).joinToString(" · ").ifBlank { freeDrivingTitle },
            bigTextLines = listOfNotNull(road, speed).filter { it.isNotBlank() },
            showStopAction = false
        )
    }

    /** Compact distance like the on-screen displays: "350 m" / "1.2 km"; null is unknown, zero is known. */
    private fun formatDistanceCompact(meters: Double?, locale: Locale): String {
        if (meters == null || meters.isNaN()) return "--"
        val knownMeters = meters.coerceAtLeast(0.0)
        val number = formatDistanceNumber(knownMeters, locale)
        return if (distanceUsesKilometers(knownMeters)) "$number km" else "$number m"
    }

    /** Wall-clock arrival time, device locale ("14:32"). */
    private fun formatEtaClock(etaMillis: Long): String =
        SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date(etaMillis))
}
