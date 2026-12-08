package com.naviveylin.core.platform

import android.content.Context
import androidx.annotation.StringRes
import com.naviveylin.core.guidance.FailureReason
import com.naviveylin.core.guidance.NavigationFailure
import com.naviveylin.core.R
import com.naviveylin.core.guidance.distanceUsesKilometers
import com.naviveylin.core.guidance.formatDistanceNumber

/**
 * The wording half of [NavigationFailure], which lives in `com.naviveylin.core` as a concept.
 *
 * The failure type carries its reason and measurements and imports nothing; turning a reason into a
 * resource id and that id into device text is the one step that needs Android, so it sits in the
 * platform half of the module (item #1050). The wording itself is unchanged.
 */

/**
 * The string resource that words [failure] (spec: `routing-failure-reporting` — Each reason is
 * worded by the surface).
 *
 * One rule for both variants, so the phone and the car cannot label the same cause differently
 * (`guidelines/UI.md` §1). A failure that names one end of the route and knows how far the nearest
 * usable road is gets the variant that states that distance.
 */
@StringRes
fun navigationFailureWordingRes(failure: NavigationFailure): Int {
    val hasDistance = failure.nearestRoadDistanceMeters != null

    return when (failure.reason) {
        FailureReason.ROUTING_DATA_UNAVAILABLE -> R.string.navigation_failure_routing_data_unavailable
        FailureReason.DATABASE_NOT_LOADED -> R.string.navigation_failure_database_not_loaded
        FailureReason.START_UNROUTABLE -> if (hasDistance) {
            R.string.navigation_failure_start_unroutable_near
        } else {
            R.string.navigation_failure_start_unroutable
        }

        FailureReason.TARGET_UNROUTABLE -> if (hasDistance) {
            R.string.navigation_failure_target_unroutable_near
        } else {
            R.string.navigation_failure_target_unroutable
        }

        FailureReason.NO_ROUTE_FOUND -> R.string.navigation_failure_no_route_found
        FailureReason.ROUTING_DATA_FAILURE -> R.string.navigation_failure_routing_data_failure
        FailureReason.ENGINE_FAILURE -> R.string.navigation_failure_engine_failure
        FailureReason.GPS_SIGNAL_MISSING -> R.string.navigation_failure_gps_signal_missing
        FailureReason.PRECISE_LOCATION_REQUIRED -> R.string.location_precise_required_navigation
        // A failure whose own surface words it carries that wording; this is the safety net for a
        // producer that raises the reason without one, and it never reads as a cause nobody can act on.
        FailureReason.UNKNOWN -> R.string.navigation_failure_unspecified
    }
}

/**
 * The text a surface shows for [failure], in the device language.
 *
 * A failure that carries a message its own surface worded ([NavigationFailure.surfaceMessage]) is
 * shown as it is; every other failure is worded here from the shared resource, so the same cause
 * reads the same way on the phone and on the car.
 *
 * @param unitMetersRes the calling surface's own `distance_unit_m` resource
 * @param unitKilometersRes the calling surface's own `distance_unit_km` resource — each surface owns
 *   its distance units, so the shared wording takes them from the caller instead of reaching for a
 *   resource this module does not have
 */
fun navigationFailureText(
    context: Context,
    failure: NavigationFailure,
    unitMetersRes: Int,
    unitKilometersRes: Int
): String {
    failure.surfaceMessage?.let { return it }

    val wording = navigationFailureWordingRes(failure)
    val meters = failure.nearestRoadDistanceMeters
        ?: return context.getString(wording)

    val unit =
        if (distanceUsesKilometers(meters)) unitKilometersRes else unitMetersRes

    return context.getString(
        wording,
        context.getString(unit, formatDistanceNumber(meters))
    )
}