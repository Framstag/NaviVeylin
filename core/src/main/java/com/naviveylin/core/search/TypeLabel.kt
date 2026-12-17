package com.naviveylin.core.search

import com.framstag.libosmscout.client.ObjectDescription
import com.framstag.libosmscout.client.PoiEntry

/**
 * The type text of a row — one decision shared by the five surfaces that show an object type: the phone
 * Places list and route picker (through [rowDetail]), the phone and car POI result rows, and the phone and
 * car candidate pickers (spec: `i18n-l10n` — An object type is shown by its description, in the device
 * language; change `fix-a-row-states-its-types-localized-name`).
 *
 * A surface shows the type's description as the client resolved it, in the device language; the technical
 * type name stands in only when the database carries no description in that language and none in English.
 * The bridge states the same contract on its fields — `LocationEntry.objectTypeDescription`,
 * `PoiEntry.objectTypeDescription`, `ObjectDescription.getObjectTypeDescription()` — and it is spelled once
 * here so the five sites cannot drift: before this seam each of them read `objectTypeName` and printed
 * `shop_supermarket` where the stylesheet carried "supermarket".
 */

/** Type text for an entry: its description, else its technical type name, else `null`. */
fun typeLabel(description: String?, name: String?): String? =
    description?.trim()?.takeIf { it.isNotEmpty() }
        ?: name?.trim()?.takeIf { it.isNotEmpty() }

/** Type text of a point-of-interest result row. */
fun poiTypeLabel(entry: PoiEntry): String? = typeLabel(entry.objectTypeDescription, entry.objectType)

/** Type text of a candidate (long-press) row. */
fun candidateTypeLabel(candidate: ObjectDescription): String? =
    typeLabel(candidate.objectTypeDescription, candidate.objectTypeName)
