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
    val destination: String?
)

/**
 * The two lines a guidance row shows: the manoeuvre itself ("Turn left") and the street or motorway it
 * leads onto. Both come from the manoeuvre's own values, worded by `:core` alone, so a view derives no
 * wording of its own (spec: `next-turn-overlay` — The second line carries the signposted destination).
 */
internal fun instructionLines(
    resolver: StringResolver,
    manoeuvre: Manoeuvre
): InstructionLines =
    InstructionLines(
        generic = ManoeuvreLabels.short(resolver, manoeuvre),
        // The thing the manoeuvre leads onto, worded by the one `:core` function the car's
        // instruction panel reads too (spec: `next-turn-overlay` — The second line carries the
        // signposted destination).
        destination = ManoeuvreLabels.leadsOnto(resolver, manoeuvre)
    )