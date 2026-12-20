package com.naviveylin.core.platform

import android.content.Context
import com.naviveylin.core.R
import com.naviveylin.core.guidance.ManoeuvreLabel
import com.naviveylin.core.guidance.StringResolver

/**
 * [StringResolver] backed by [Context.getString]: the id lookup, and the one table that maps a
 * [ManoeuvreLabel] key to the `R.string` id that carries its wording.
 *
 * The table is here and not in `com.naviveylin.core.guidance` on purpose (issue #1278): the package that owns the
 * keys is a `concept`, which may import nothing of ours, and `com.naviveylin.core.R` is ours. A `platform`
 * package may hold it, so the key lives where the wording is composed and the id lives where the device is
 * reached.
 */
fun Context.stringResolver(): StringResolver = object : StringResolver {
    override fun get(resId: Int, vararg args: Any): String = getString(resId, *args)

    override fun get(label: ManoeuvreLabel, vararg args: Any): String = getString(label.stringRes, *args)
}

/** The `:core` string that carries [this] label's wording. */
internal val ManoeuvreLabel.stringRes: Int
    get() = when (this) {
        ManoeuvreLabel.START -> R.string.nav_start
        ManoeuvreLabel.ARRIVE -> R.string.nav_arrive
        ManoeuvreLabel.ROUNDABOUT -> R.string.nav_roundabout
        ManoeuvreLabel.EXIT_ROUNDABOUT -> R.string.nav_exit_roundabout
        ManoeuvreLabel.ENTER_MOTORWAY -> R.string.nav_enter_motorway
        ManoeuvreLabel.LEAVE_MOTORWAY -> R.string.nav_leave_motorway
        ManoeuvreLabel.CONTINUE_ON -> R.string.nav_continue_on
        ManoeuvreLabel.ENTER_ONTO -> R.string.nav_enter_onto
        ManoeuvreLabel.EXIT_ONTO -> R.string.nav_exit_onto
        ManoeuvreLabel.KEEP_ONTO -> R.string.nav_keep_onto
        ManoeuvreLabel.TOWARDS -> R.string.nav_towards
        ManoeuvreLabel.TURN_INTO -> R.string.nav_turn_into
        ManoeuvreLabel.STRAIGHT_ON -> R.string.nav_straight_on
        ManoeuvreLabel.TURN_LEFT -> R.string.nav_turn_left
        ManoeuvreLabel.TURN_RIGHT -> R.string.nav_turn_right
        ManoeuvreLabel.TURN_SLIGHTLY_LEFT -> R.string.nav_turn_slightly_left
        ManoeuvreLabel.TURN_SLIGHTLY_RIGHT -> R.string.nav_turn_slightly_right
        ManoeuvreLabel.TURN_SHARP_LEFT -> R.string.nav_turn_sharp_left
        ManoeuvreLabel.TURN_SHARP_RIGHT -> R.string.nav_turn_sharp_right
        ManoeuvreLabel.KEEP_LEFT -> R.string.nav_keep_left
        ManoeuvreLabel.KEEP_RIGHT -> R.string.nav_keep_right
        ManoeuvreLabel.KEEP_SLIGHTLY_LEFT -> R.string.nav_keep_slightly_left
        ManoeuvreLabel.KEEP_SLIGHTLY_RIGHT -> R.string.nav_keep_slightly_right
        ManoeuvreLabel.KEEP_SHARP_LEFT -> R.string.nav_keep_sharp_left
        ManoeuvreLabel.KEEP_SHARP_RIGHT -> R.string.nav_keep_sharp_right
        ManoeuvreLabel.KEEP_STRAIGHT -> R.string.nav_keep_straight
        ManoeuvreLabel.PASSING -> R.string.nav_passing
        ManoeuvreLabel.CAR_PASSING -> R.string.nav_car_passing
        ManoeuvreLabel.CAR_DESTINATION -> R.string.nav_car_destination
        ManoeuvreLabel.CAR_TARGET_DESTINATION -> R.string.nav_car_target_destination
    }
