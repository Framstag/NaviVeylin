package com.naviveylin.core.guidance

/**
 * The wording a route row is built from, as keys: one entry per label [ManoeuvreLabels] composes a row from
 * (spec: `turn-instruction-localization` — Route analysis rows are localized from the step model).
 *
 * The keys are the concept's own, so a `concept` package composes a row without naming `R.string` — the id that
 * carries the wording is the resolving surface's business (`StringResolver.get(label, …)`, whose device
 * implementation lives in `com.naviveylin.core.platform`). Until issue #1278 this enum's work was done by a
 * `R.string` import in the concept, which `concept imports nothing of ours` forbids and the ratchet's baseline
 * entry hid.
 */
enum class ManoeuvreLabel {

    /** "Start". */
    START,

    /** "Arrive". */
    ARRIVE,

    /** "At the roundabout". */
    ROUNDABOUT,

    /** "Exit the roundabout". */
    EXIT_ROUNDABOUT,

    /** "Enter the motorway". */
    ENTER_MOTORWAY,

    /** "Leave the motorway". */
    LEAVE_MOTORWAY,

    /** "Continue on …". */
    CONTINUE_ON,

    /** "Enter …" — a motorway whose name is known. */
    ENTER_ONTO,

    /** "Leave the motorway onto …". */
    EXIT_ONTO,

    /** "Exit N onto …". */
    KEEP_ONTO,

    /** "towards …". */
    TOWARDS,

    /** "Turn into …" / "… ". */
    TURN_INTO,

    /** "Straight on". */
    STRAIGHT_ON,

    /** "Turn left". */
    TURN_LEFT,

    /** "Turn right". */
    TURN_RIGHT,

    /** "Turn slightly left". */
    TURN_SLIGHTLY_LEFT,

    /** "Turn slightly right". */
    TURN_SLIGHTLY_RIGHT,

    /** "Turn sharp left". */
    TURN_SHARP_LEFT,

    /** "Turn sharp right". */
    TURN_SHARP_RIGHT,

    /** "Keep left". */
    KEEP_LEFT,

    /** "Keep right". */
    KEEP_RIGHT,

    /** "Keep slightly left". */
    KEEP_SLIGHTLY_LEFT,

    /** "Keep slightly right". */
    KEEP_SLIGHTLY_RIGHT,

    /** "Keep sharp left". */
    KEEP_SHARP_LEFT,

    /** "Keep sharp right". */
    KEEP_SHARP_RIGHT,

    /** "Keep straight". */
    KEEP_STRAIGHT,

    /** "passing …" — the named place the route passes on the leg that ends here. */
    PASSING,

    /** Car-compact: "pass …" — the car's passing clause without the phone's "…ing". */
    CAR_PASSING,

    /** Car-compact: "→ …" — a signposted destination with no target beside it. */
    CAR_DESTINATION,

    /** Car-compact: "… → …" — a target and its signposted destination. */
    CAR_TARGET_DESTINATION,
}

/**
 * Resolves one of [ManoeuvreLabel]'s keys to the device's wording, with the label's own format arguments.
 *
 * [StringResolver] is this seam plus the id-based lookup the notification and style text still need, so every
 * surface that already passes a resolver passes this one unchanged.
 */
fun interface ManoeuvreLabelText {
    fun get(label: ManoeuvreLabel, vararg args: Any): String
}
