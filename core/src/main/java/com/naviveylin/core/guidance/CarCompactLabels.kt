package com.naviveylin.core.guidance

import com.framstag.libosmscout.client.RouteStep

/**
 * The car's compact wording, beside the phone's [ManoeuvreLabels], which stay byte-identical
 * (spec: `auto/navigation-view` — The car step keeps only what its icon cannot say;
 * spec: `auto-navigation-hints`; spec: `turn-instruction-localization`; issue #1456).
 *
 * On the car the manoeuvre icon already draws the direction and the roundabout exit ordinal, so the
 * instruction panel cue, the rail-widget primary title and the route-description row text keep only
 * what the icon cannot say: the target (street, motorway reference, and a signposted destination as
 * `A8 → München`), plus the place the leg passes (`Hauptstraße pass Markt`, German
 * `Hauptstraße an Markt vorbei`). A manoeuvre that names no target keeps its short wording, so a
 * roundabout exit without a target still reads `Exit 3` and nothing is ever empty.
 */
object CarCompactLabels {

    /**
     * The compact car wording for [manoeuvre]: its target, or its short wording when it names no
     * target, with the passing clause for [place] when the leg carries one.
     */
    fun cue(resolver: ManoeuvreLabelText, manoeuvre: Manoeuvre, place: String? = null): String {
        val base = when (manoeuvre.kind) {
            // Start, arrival and roundabout entry keep their own short wording on every surface.
            RouteStep.Kind.START,
            RouteStep.Kind.TARGET,
            RouteStep.Kind.ROUNDABOUT_ENTER -> ManoeuvreLabels.short(resolver, manoeuvre)
            else -> target(resolver, manoeuvre) ?: ManoeuvreLabels.short(resolver, manoeuvre)
        }
        return listOfNotNull(base.takeIf { it.isNotBlank() }, passing(resolver, place))
            .joinToString(" ")
    }

    /**
     * The thing the manoeuvre leads onto in car-compact wording: street or motorway reference, with a
     * signposted destination beside it as `A8 → München` (or `→ München` when it names nothing else),
     * or `null` when the manoeuvre names nothing, so no cue ends in a dangling arrow.
     */
    fun target(resolver: ManoeuvreLabelText, manoeuvre: Manoeuvre): String? {
        val sign = manoeuvre.destination?.takeIf { carriesDestination(manoeuvre) }
        val candidate = when (manoeuvre.kind) {
            RouteStep.Kind.MOTORWAY_ENTER, RouteStep.Kind.MOTORWAY_CHANGE ->
                manoeuvre.motorwayTo ?: manoeuvre.displayName
            else -> manoeuvre.displayName
        }
        val target = candidate?.takeIf { it.isNotBlank() }
        return when {
            target == null -> sign?.let { resolver.get(ManoeuvreLabel.CAR_DESTINATION, it) }
            sign == null -> target
            sign == target -> target
            else -> resolver.get(ManoeuvreLabel.CAR_TARGET_DESTINATION, target, sign)
        }
    }

    /**
     * The compact passing clause — `pass <place>` (German `an <place> vorbei`) — or `null` when the
     * leg passes no named place.
     */
    fun passing(resolver: ManoeuvreLabelText, place: String?): String? =
        place?.takeIf { it.isNotBlank() }?.let { resolver.get(ManoeuvreLabel.CAR_PASSING, it) }

    private fun carriesDestination(manoeuvre: Manoeuvre): Boolean =
        manoeuvre.destination != null &&
            (
                manoeuvre.kind == RouteStep.Kind.MOTORWAY_ENTER ||
                    manoeuvre.kind == RouteStep.Kind.MOTORWAY_CHANGE ||
                    manoeuvre.kind == RouteStep.Kind.MOTORWAY_LEAVE
                )
}
