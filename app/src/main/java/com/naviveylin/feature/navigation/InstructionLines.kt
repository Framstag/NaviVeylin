package com.naviveylin.feature.navigation

import com.naviveylin.core.guidance.Manoeuvre
import com.naviveylin.core.guidance.ManoeuvreLabels
import com.naviveylin.core.guidance.StringResolver

/**
 * The two lines a guidance row shows, worded from `:core` alone so `ui.navigation` reaches its
 * feature (`package-structure` — a platform package mirrors a feature it reaches; item #1059).
 */
internal data class InstructionLines(
    val generic: String,
    val destination: String?,
    /**
     * The named place the route passes on the leg that ends at this manoeuvre, worded by `:core`'s one
     * [ManoeuvreLabels.passing]; `null` when the leg passes none, so the row never carries an empty
     * clause.
     */
    val passes: String? = null
)

/**
 * The lines a guidance row shows: the manoeuvre itself ("Turn left"), the street or motorway it
 * leads onto, and — when the route carries one — the place it passes on the way. All three come from
 * the manoeuvre's own values and from the route's own published records, worded by `:core` alone:
 * [place] is `passedPlaceFrom(state.steps, step)`'s answer, resolved by the caller once rather than
 * re-derived by a view (spec: `auto-navigation-hints` — An instruction names what the manoeuvre
 * passes; `guidelines/UI.md` §6).
 */
internal fun instructionLines(
    resolver: StringResolver,
    manoeuvre: Manoeuvre,
    place: String? = null
): InstructionLines =
    InstructionLines(
        generic = ManoeuvreLabels.short(resolver, manoeuvre),
        // The thing the manoeuvre leads onto, worded by the one `:core` function the car's
        // instruction panel reads too (spec: `next-turn-overlay` — The second line carries the
        // signposted destination).
        destination = ManoeuvreLabels.leadsOnto(resolver, manoeuvre),
        passes = ManoeuvreLabels.passing(resolver, place)
    )