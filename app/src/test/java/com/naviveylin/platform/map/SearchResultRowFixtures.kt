package com.naviveylin.platform.map

import com.framstag.libosmscout.client.LocationEntry

/**
 * Plain search-result fixtures for the phone row cases.
 *
 * They live in their own file so a case that pins native graphics
 * (`SearchResultRowArtworkRasterTest`) names no client package and stays outside
 * the stub-sandbox rule (guidelines/BuildTests.md §6a) — `LocationEntry` is a
 * plain Java data object and loads no native library.
 */
internal fun searchResultRowEntry(): LocationEntry = LocationEntry().apply {
    label = "Deutsches Bergbau-Museum"
    region = arrayOf("Bochum")
    lat = 51.4866
    lon = 7.2081
}
