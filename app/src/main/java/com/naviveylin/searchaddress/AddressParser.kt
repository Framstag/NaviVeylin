package com.naviveylin.searchaddress

import com.framstag.libosmscout.client.LocationEntry
import com.naviveylin.core.addressbook.ContactPostalAddress

/**
 * Parsed components of a free-text address query (spec: fix-address-lookup-accuracy —
 * full formatted address resolution). Postal codes embedded in the street field are
 * extracted, not treated as house numbers.
 */
data class ParsedAddress(
    val street: String,
    val streetWithHouse: String,
    val houseNumber: String,
    val postalCode: String,
    val city: String,
    val region: String
)

/**
 * Effective address components of a contact after merging its structured
 * fields with its formatted address (spec: address-book-search — formatted
 * address source). Structured values always win; the formatted text only
 * fills components the structured fields do not supply.
 */
data class AddressComponents(
    val street: String,
    val houseNumber: String,
    val postalCode: String,
    val city: String
)

/**
 * Parser for free-text address queries and normalization of structured address
 * fields. Handles comma- and space-separated component orders:
 * "Erbstollenstraße 10, 58454 Witten", "Erbstollenstraße 10 58454 Witten",
 * and postal codes glued to the street field.
 */
object AddressParser {

    private val HOUSE_NUMBER_END = Regex("\\s+(\\d+[a-zA-Z]?(?:\\s*[-–]\\s*\\d+[a-zA-Z]?)?)$")
    private val HOUSE_NUMBER_START = Regex("^(\\d+[a-zA-Z]?(?:\\s*[-–]\\s*\\d+[a-zA-Z]?)?)\\s+")
    // Split on commas or whitespace only: house-number ranges ("1-3") and
    // hyphenated streets stay one token.
    private val COMBO_SPLIT = Regex("\\s*,\\s*|\\s+")
    // Tokens that describe the country or state, not the city; ignored when
    // picking the city/region from the address tail.
    private val CITY_STOP_WORDS = setOf(
        "germany", "deutschland", "de",
        "nrw", "nordrhein", "westfalen", "nordrhein-westfalen",
        "north", "rhine", "westphalia"
    )

    /**
     * Parse a free-text query into address components. Returns null when the
     * text carries no street-like content (pure city/PLZ queries).
     */
    fun parse(query: String): ParsedAddress? {
        val text = query.trim()
        if (text.isEmpty()) return null

        // The street portion ends at the postal code token (any position);
        // everything after it is the city/region tail. Comma or space
        // separation behave identically ("Erbstollenstraße 10, 58454 Witten"
        // vs "Erbstollenstraße 10 58454 Witten").
        val tokens = text.split(COMBO_SPLIT).filter { it.isNotEmpty() }
        val plzIndex = tokens.indexOfFirst { isPostal(it) }
        val streetTokens = if (plzIndex >= 0) tokens.take(plzIndex) else tokens
        if (streetTokens.isEmpty()) return null
        val streetRaw = streetTokens.joinToString(" ")
        val tail = if (plzIndex >= 0 && plzIndex + 1 < tokens.size) {
            tokens.drop(plzIndex + 1).joinToString(" ")
        } else {
            ""
        }

        val postalCode = tokens.firstOrNull { isPostal(it) } ?: ""

        val houseNumber = houseNumber(streetRaw).orEmpty()
        val streetName = streetWithoutHouseNumber(streetRaw)
        if (streetName.isEmpty()) return null

        // Tail city/region, case-preserving ("Witten" not "witten").
        val tailTokens = tail.split(COMBO_SPLIT).filter { it.isNotEmpty() && !isPostal(it) }
        val city = tailTokens.firstOrNull { !CITY_STOP_WORDS.contains(it.lowercase()) } ?: ""
        val regionAll = tailTokens.filter { it.lowercase() != city.lowercase() && !CITY_STOP_WORDS.contains(it.lowercase()) }
        val region = regionAll.joinToString(" ")

        if (houseNumber.isEmpty() && postalCode.isEmpty() && city.isEmpty()) {
            // Bare street-name-only queries are not address-like; the raw
            // string search handles them.
            return null
        }

        return ParsedAddress(
            street = streetName,
            streetWithHouse = listOf(streetName, houseNumber).filter { it.isNotEmpty() }.joinToString(" "),
            houseNumber = houseNumber,
            postalCode = postalCode,
            city = city,
            region = region
        )
    }

    /**
     * Normalize a structured street field: strip an embedded trailing postal
     * code (the separate postal-code field wins when present), split off the
     * house number. Returns (streetName, houseNumber, postalCode).
     */
    fun normalizeStreetField(street: String, fieldPostalCode: String): Triple<String, String, String> {
        var raw = street.trim()
        var postal = fieldPostalCode.trim()
        val embedded = findPostal(raw)
        // An embedded trailing postal code is never part of the street name —
        // whether or not the separate field supplies the value.
        if (embedded != null) {
            // An embedded trailing postal code is never part of the street
            // name — whether or not the separate field supplies the value.
            raw = Regex("\\s+" + Regex.escape(embedded) + "$").replace(raw, "")
            if (postal.isEmpty()) {
                postal = embedded
            }
        }
        val house = houseNumber(raw).orEmpty()
        val name = streetWithoutHouseNumber(raw)
        return Triple(name, house, postal)
    }

    /**
     * Merge a contact's structured address fields with its formatted address
     * (`ContactsContract.CommonDataKinds.StructuredPostal.FORMATTED_ADDRESS`)
     * into the components used for resolution (spec: address-book-search —
     * resolution from formatted address only, formatted address completes
     * partial components).
     *
     * Structured values win; [formatted] is parsed only when a component is
     * missing (street, city, or postal code) and fills exactly the gaps. The
     * street field is normalized first, so an embedded postal code is never
     * taken as the house number. The [region] is the last resort for the city.
     */
    fun components(
        street: String,
        postalCode: String,
        city: String,
        region: String,
        formatted: String
    ): AddressComponents {
        val (streetName, houseNumber, postalFromStreet) = normalizeStreetField(street, postalCode)
        val structuredCity = city.trim()
        val parsed = if (streetName.isEmpty() ||
            structuredCity.isEmpty() ||
            postalFromStreet.isEmpty()
        ) {
            parse(formatted)
        } else {
            null
        }
        return AddressComponents(
            street = streetName.ifEmpty { parsed?.street.orEmpty() },
            houseNumber = houseNumber.ifEmpty { parsed?.houseNumber.orEmpty() },
            postalCode = postalFromStreet.ifEmpty { parsed?.postalCode.orEmpty() },
            city = structuredCity.ifEmpty { parsed?.city.orEmpty() }.ifEmpty { region.trim() }
        )
    }

    /**
     * Stable identity of a contact address, used to collapse the same address
     * stored twice (e.g. the person exists in two synchronized address books)
     * and to key the address picker list (spec: address-book-search "Identical
     * addresses from two accounts collapse").
     *
     * Components are merged with the formatted address first, so a
     * component-only row and a formatted-only row of the same address compare
     * equal, then normalized (trimmed, lower-cased, `ß` folded to `ss`).
     */
    fun identityKey(address: ContactPostalAddress): String {
        val components = components(
            street = address.street,
            postalCode = address.postalCode,
            city = address.city,
            region = address.region,
            formatted = address.formatted
        )
        return listOf(
            components.street,
            components.houseNumber,
            components.postalCode,
            components.city
        ).joinToString("|") { it.trim().lowercase().replace("ß", "ss") }
    }

    /** Trailing or leading house number of a street string, e.g. "1", "12a", "1-3". */
    fun houseNumber(street: String): String? {
        val trimmed = street.trim()
        HOUSE_NUMBER_END.find(trimmed)?.let { return it.groupValues[1] }
        return HOUSE_NUMBER_START.find(trimmed)?.groupValues?.get(1)
    }

    /** Street string without its house number, e.g. "Main Street 1" -> "Main Street". */
    fun streetWithoutHouseNumber(street: String): String {
        val trimmed = street.trim()
        return HOUSE_NUMBER_START.replace(HOUSE_NUMBER_END.replace(trimmed, ""), "").trim()
    }

    /** Lowercase, ß-normalized token list ("Straße" and "Strasse" compare equal). */
    fun tokenize(text: String): List<String> =
        text.lowercase().replace("ß", "ss")
            .split(COMBO_SPLIT).filter { it.isNotEmpty() }

    /** ß-normalized lowercase form for substring matching against tokens. */
    fun normalizedLower(text: String): String =
        text.lowercase().replace("ß", "ss")

    private fun findPostal(text: String): String? =
        text.split(COMBO_SPLIT).firstOrNull { isPostal(it) }

    private fun isPostal(token: String): Boolean =
        token.length == 5 && token.all { it.isDigit() }
}

/**
 * Shared ranking for address resolution: house-level address > street/place >
 * POI > region; native exact match > candidate; house number, street tokens,
 * city and postal code all add score. Structured regions score at or above
 * POI hits so city-only queries do not surface free-text bus stops. Stable
 * sort: ties keep the native result order.
 */
object AddressRanker {

    /**
     * @param streetTokens tokens of the street name (with house number removed)
     * @param houseNumberParts tokens of the house number, e.g. ["10"], empty when none
     */
    fun rank(
        results: List<LocationEntry>,
        streetTokens: List<String>,
        cityTokens: List<String>,
        houseNumberParts: List<String>,
        postalCode: String
    ): List<LocationEntry> {
        val query = RankQuery(streetTokens, cityTokens, houseNumberParts, postalCode.trim().lowercase())
        return results.sortedByDescending { entry -> scoreOf(entry, query) }
    }

    /** The ranking inputs, normalised once per query. */
    private class RankQuery(
        val streetTokens: List<String>,
        val cityTokens: List<String>,
        val houseNumberParts: List<String>,
        val postal: String
    )

    /** One entry's score: what kind of object it is, then the evidence the query named. */
    private fun scoreOf(entry: LocationEntry, query: RankQuery): Int {
        val label = AddressParser.normalizedLower(entry.label ?: "")
        val labelTokens = AddressParser.tokenize(entry.label ?: "")
        val regionText = regionTextOf(entry)
        var score = typeScore(entry.objectType)
        if (matchedExactly(entry)) score += 25
        score += houseScore(labelTokens, query.houseNumberParts)
        score += query.streetTokens.count { label.contains(it) } * 4
        score += cityScore(regionText, label, query.cityTokens)
        score += postalScore(regionText, label, query.postal)
        score += streetPenalty(label, query.streetTokens)
        return score
    }

    /** What an entry's object type is worth on its own, before the query's evidence is read. */
    private fun typeScore(objectType: String?): Int = when (objectType) {
        "address" -> 100
        "place" -> 30
        "poi" -> 5
        // Admin regions must beat free-text POIs for city-only queries.
        "boundary_administrative" -> 20
        else -> 0
    }

    /** The house-number evidence: the label states one of the parts the query named. */
    private fun houseScore(labelTokens: List<String>, houseNumberParts: List<String>): Int =
        if (houseNumberParts.isNotEmpty() && houseNumberParts.any { labelTokens.contains(it) }) 10 else 0

    /** The city evidence: a named city token is in the region text or the label, or its absence costs. */
    private fun cityScore(regionText: String, label: String, cityTokens: List<String>): Int {
        if (cityTokens.isEmpty()) return 0
        val matched = cityTokens.any { regionText.contains(it) } || cityTokens.any { label.contains(it) }
        return if (matched) 8 else -15
    }

    /** The postal-code evidence: a named code is in the region text or the label. */
    private fun postalScore(regionText: String, label: String, postal: String): Int {
        if (postal.isEmpty()) return 0
        return if (regionText.contains(postal) || label.contains(postal)) 10 else 0
    }

    /** A result that states no street token the query named falls behind the ones that do. */
    private fun streetPenalty(label: String, streetTokens: List<String>): Int =
        if (streetTokens.isNotEmpty() && streetTokens.none { label.contains(it) }) -30 else 0

    /** Every region attribute of an entry, folded into one searchable text. */
    private fun regionTextOf(entry: LocationEntry): String = buildString {
        entry.region?.forEach { append(' '); append(AddressParser.normalizedLower(it)) }
        entry.adminRegionHierarchy?.let { append(' '); append(AddressParser.normalizedLower(it)) }
        entry.postalArea?.let { append(' '); append(it.lowercase()) }
    }

    /** True when the entry's label contains any street token (structured street/address evidence). */
    fun hasStreetEvidence(entry: LocationEntry, streetTokens: List<String>): Boolean {
        val label = AddressParser.normalizedLower(entry.label ?: "")
        return streetTokens.isNotEmpty() && streetTokens.any { label.contains(it) }
    }

    /**
     * True when one of the entry's *name* attributes matched the query exactly
     * (spec: search-result-ranking — "Perfect match classification uses native
     * per-attribute quality").
     *
     * Reads the per-attribute qualities rather than the collapsed
     * `matchQuality`: that field is search-tier-specific — it counts a
     * GPS-scope-derived admin-region match as a match, and since
     * `search-result-ranking` it no longer reports `match` for a text-index hit
     * whose name merely contains the query tokens.
     *
     * Falls back to the collapsed field only when the native library is older
     * and reports no per-attribute quality at all (design D11).
     */
    private fun matchedExactly(entry: LocationEntry): Boolean {
        val nameQualities = listOf(
            entry.locationMatchQuality,
            entry.addressMatchQuality,
            entry.poiMatchQuality
        )
        if (nameQualities.any { it != null }) {
            return nameQualities.any { it == "match" }
        }
        return entry.matchQuality == "match"
    }
}
