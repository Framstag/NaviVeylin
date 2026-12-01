package com.naviveylin.feature.share

/**
 * A location shared into NaviVeylin from another app, parsed from the intent.
 *
 * Exactly one of the two forms is populated:
 * - coordinates ([lat]/[lon], with an optional name hint in [label]) — a raw geo point
 * - [query] — free-text address/place name without coordinates
 */
data class SharedLocationRequest(
    val lat: Double? = null,
    val lon: Double? = null,
    val label: String? = null,
    val query: String? = null
) {
    /** True when the request carries usable coordinates. */
    val hasCoordinates: Boolean get() = lat != null && lon != null
}

/**
 * What a shared intent turned into on the phone.
 *
 * - [Request] — a usable location: coordinates (with a name hint) or free text.
 * - [UnusableLink] — a recognized map link that carries neither a coordinate nor a place
 *   name. It is reported with a hint; its text never reaches the search field (spec:
 *   share/location-receiving — An unreadable shared map link is reported, never searched).
 */
sealed interface SharedLocationOutcome {
    data class Request(val request: SharedLocationRequest) : SharedLocationOutcome
    data object UnusableLink : SharedLocationOutcome
}
