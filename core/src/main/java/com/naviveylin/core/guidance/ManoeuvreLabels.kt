package com.naviveylin.core.guidance

import com.framstag.libosmscout.client.RouteStep
import com.framstag.libosmscout.client.TurnType


/**
 * Localized text for a route row, built from the manoeuvre's own values (spec:
 * `turn-instruction-localization` — Route analysis rows are localized from the step model).
 *
 * The native layer publishes values, never sentences ([Manoeuvre]), so every word a row shows is
 * resolved here from `:core` resources in the device language — the same wording every other
 * surface uses: one wording set, resolved from `:core` resources.
 *
 * `short` is the manoeuvre alone ("Turn left", "Exit 3", "Keep left"); `leadsOnto` is the thing the
 * manoeuvre leads onto ("Hauptstraße", "A8 towards München"), and `description` composes the two
 * ("Turn left into Hauptstraße"). A manoeuvre that names nothing is its own description, so no row
 * ever ends in a dangling preposition.
 */
object ManoeuvreLabels {

    /** Localized text for the manoeuvre alone. */
    fun short(resolver: ManoeuvreLabelText, manoeuvre: Manoeuvre): String = when (manoeuvre.kind) {
        RouteStep.Kind.START -> resolver.get(ManoeuvreLabel.START)
        RouteStep.Kind.TARGET -> resolver.get(ManoeuvreLabel.ARRIVE)
        RouteStep.Kind.ROUNDABOUT_ENTER -> resolver.get(ManoeuvreLabel.ROUNDABOUT)
        RouteStep.Kind.ROUNDABOUT_LEAVE -> exitText(resolver, manoeuvre)
        RouteStep.Kind.MOTORWAY_ENTER -> resolver.get(ManoeuvreLabel.ENTER_MOTORWAY)
        RouteStep.Kind.MOTORWAY_CHANGE -> keepText(resolver, manoeuvre.move)
        RouteStep.Kind.MOTORWAY_LEAVE -> resolver.get(ManoeuvreLabel.LEAVE_MOTORWAY)
        RouteStep.Kind.NAME_CHANGE -> resolver.get(ManoeuvreLabel.CONTINUE_ON, manoeuvre.displayName ?: "")
        RouteStep.Kind.TURN -> turnText(resolver, manoeuvre.move)
        // An unmapped manoeuvre (a kind the model carries but no wording exists for) renders the
        // neutral turn wording, never an empty row and never native text — none is published
        // (spec: `turn-instruction-localization` — the retired fallback's migration).
        RouteStep.Kind.INFORMATIVE, RouteStep.Kind.UNKNOWN ->
            manoeuvre.displayName ?: resolver.get(ManoeuvreLabel.STRAIGHT_ON)
    }

    /**
     * Localized text for the row: the manoeuvre plus the thing it leads onto, where the kind
     * composes one.
     */
    fun description(resolver: ManoeuvreLabelText, manoeuvre: Manoeuvre): String {
        val short = short(resolver, manoeuvre)
        val name = leadsOnto(resolver, manoeuvre) ?: return short
        return when (manoeuvre.kind) {
            // The start and the arrival carry no street in their wording, exactly as on the live path.
            RouteStep.Kind.START, RouteStep.Kind.TARGET -> short
            RouteStep.Kind.ROUNDABOUT_ENTER -> short
            RouteStep.Kind.ROUNDABOUT_LEAVE ->
                resolver.get(ManoeuvreLabel.EXIT_ONTO, manoeuvre.roundaboutExit ?: 0, name)
            RouteStep.Kind.MOTORWAY_ENTER -> resolver.get(ManoeuvreLabel.ENTER_ONTO, name)
            RouteStep.Kind.MOTORWAY_CHANGE -> resolver.get(ManoeuvreLabel.KEEP_ONTO, short, name)
            // A leave may name nothing but its sign, and "Leave motorway onto towards Essen" is not
            // a sentence: the sign becomes the clause itself.
            RouteStep.Kind.MOTORWAY_LEAVE ->
                if (compositionTarget(manoeuvre) == null) {
                    signDestination(manoeuvre)
                        ?.let { "$short ${resolver.get(ManoeuvreLabel.TOWARDS, it)}" }
                        ?: short
                } else {
                    resolver.get(ManoeuvreLabel.KEEP_ONTO, short, name)
                }
            RouteStep.Kind.NAME_CHANGE -> short
            RouteStep.Kind.TURN -> resolver.get(ManoeuvreLabel.TURN_INTO, short, name)
            RouteStep.Kind.INFORMATIVE, RouteStep.Kind.UNKNOWN -> short
        }
    }

    /**
     * The thing this manoeuvre leads onto: the street it names, or the motorway a motorway
     * manoeuvre leads onto — plus, for a motorway manoeuvre that carries a signposted destination,
     * that destination beside it ("A8 Richtung München"). The clause is a `:core` resource, so every
     * surface words the manoeuvre alike (spec: `turn-instruction-localization` — A motorway
     * manoeuvre names the signposted destination).
     *
     * A leave that names nothing but its sign (a motorway exit whose step carries the record and no
     * street) leads onto `towards <destination>`: a bare place name is not what a second line or a
     * car target street says. A record that merely repeats the target (a way tagged
     * `destination=A 45`) adds no clause — "A 45 towards A 45" says nothing.
     *
     * `null` when the manoeuvre leads onto nothing it can name, so no surface ends in a dangling
     * preposition.
     */
    fun leadsOnto(resolver: ManoeuvreLabelText, manoeuvre: Manoeuvre): String? {
        val sign = signDestination(manoeuvre)
        val target = compositionTarget(manoeuvre)
        return when {
            target == null -> sign?.let { resolver.get(ManoeuvreLabel.TOWARDS, it) }
            sign == null -> target
            sign == target -> target
            else -> "$target ${resolver.get(ManoeuvreLabel.TOWARDS, sign)}"
        }
    }

    /**
     * The clause that names the place the route passes, or `null` when the leg carries no named place —
     * both surfaces word it through this one function, so the phone's line and the car's cue cannot name
     * different places for one position (spec: `auto-navigation-hints` — An instruction names what the
     * manoeuvre passes; `guidelines/UI.md` §6).
     */
    fun passing(resolver: ManoeuvreLabelText, place: String?): String? =
        place?.takeIf { it.isNotBlank() }?.let { resolver.get(ManoeuvreLabel.PASSING, it) }

    /**
     * Whether the manoeuvre's signposted destination is a wording input for it: a motorway enter,
     * change or leave that carries the record, never a plain turn whose way happens to be tagged
     * (design D5 of `motorway-destination-hint`).
     */
    fun carriesDestination(manoeuvre: Manoeuvre): Boolean =
        manoeuvre.destination != null &&
            (
                manoeuvre.kind == RouteStep.Kind.MOTORWAY_ENTER ||
                    manoeuvre.kind == RouteStep.Kind.MOTORWAY_CHANGE ||
                    manoeuvre.kind == RouteStep.Kind.MOTORWAY_LEAVE
                )

    /** The record this manoeuvre words, or `null` when its kind does not word one. */
    private fun signDestination(manoeuvre: Manoeuvre): String? =
        manoeuvre.destination?.takeIf { carriesDestination(manoeuvre) }

    /**
     * The name the row composes: the motorway a motorway manoeuvre leads onto, else the street the
     * manoeuvre names. `null` when the manoeuvre names nothing, so no row ends in a dangling
     * preposition.
     */
    private fun compositionTarget(manoeuvre: Manoeuvre): String? {
        val candidate = when (manoeuvre.kind) {
            RouteStep.Kind.MOTORWAY_ENTER, RouteStep.Kind.MOTORWAY_CHANGE ->
                manoeuvre.motorwayTo ?: manoeuvre.displayName
            else -> manoeuvre.displayName
        }
        return candidate?.takeIf { it.isNotBlank() }
    }

    /** The roundabout exit with its ordinal, or the bare roundabout when no ordinal is known. */
    private fun exitText(resolver: ManoeuvreLabelText, manoeuvre: Manoeuvre): String =
        when (val exit = manoeuvre.roundaboutExit) {
            null -> resolver.get(ManoeuvreLabel.ROUNDABOUT)
            else -> resolver.get(ManoeuvreLabel.EXIT_ROUNDABOUT, exit)
        }

    private fun turnText(resolver: ManoeuvreLabelText, move: TurnType?): String = when (move) {
        TurnType.SHARP_LEFT -> resolver.get(ManoeuvreLabel.TURN_SHARP_LEFT)
        TurnType.LEFT -> resolver.get(ManoeuvreLabel.TURN_LEFT)
        TurnType.SLIGHTLY_LEFT -> resolver.get(ManoeuvreLabel.TURN_SLIGHTLY_LEFT)
        TurnType.SLIGHTLY_RIGHT -> resolver.get(ManoeuvreLabel.TURN_SLIGHTLY_RIGHT)
        TurnType.RIGHT -> resolver.get(ManoeuvreLabel.TURN_RIGHT)
        TurnType.SHARP_RIGHT -> resolver.get(ManoeuvreLabel.TURN_SHARP_RIGHT)
        // An absent move is not a turn direction the route described: "straight on" is the only
        // wording that claims nothing the route did not say (spec: `turn-instruction-localization`).
        TurnType.STRAIGHT_ON, null -> resolver.get(ManoeuvreLabel.STRAIGHT_ON)
        else -> resolver.get(ManoeuvreLabel.STRAIGHT_ON)
    }

    private fun keepText(resolver: ManoeuvreLabelText, move: TurnType?): String = when (move) {
        TurnType.SHARP_LEFT -> resolver.get(ManoeuvreLabel.KEEP_SHARP_LEFT)
        TurnType.LEFT -> resolver.get(ManoeuvreLabel.KEEP_LEFT)
        TurnType.SLIGHTLY_LEFT -> resolver.get(ManoeuvreLabel.KEEP_SLIGHTLY_LEFT)
        TurnType.SLIGHTLY_RIGHT -> resolver.get(ManoeuvreLabel.KEEP_SLIGHTLY_RIGHT)
        TurnType.RIGHT -> resolver.get(ManoeuvreLabel.KEEP_RIGHT)
        TurnType.SHARP_RIGHT -> resolver.get(ManoeuvreLabel.KEEP_SHARP_RIGHT)
        TurnType.STRAIGHT_ON, null -> resolver.get(ManoeuvreLabel.KEEP_STRAIGHT)
        else -> resolver.get(ManoeuvreLabel.KEEP_STRAIGHT)
    }
}
