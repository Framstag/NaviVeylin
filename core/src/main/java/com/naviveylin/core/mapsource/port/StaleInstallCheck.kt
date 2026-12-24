package com.naviveylin.core.mapsource.port

/**
 * What an installed database's type set says about the stylesheet the app ships.
 *
 * Three answers, and the third is the one that keeps the check honest: a database whose `types.dat`
 * this build cannot read is not judged at all, so a `FILE_FORMAT_VERSION` bump answers `Unknown`
 * rather than reporting every declared name as missing (design D1, the recorded decision on item
 * #880).
 *
 * Spec `map-updates` — "An installed database that predates the shipped stylesheet is reported".
 */
sealed interface InstalledTypeVerdict {

    /**
     * The database lacks declared names, so its data predates the app's stylesheet.
     *
     * @param count the number of declared names the database does not carry
     * @param sample up to a handful of the missing names, sorted, for the record and the log
     */
    data class Missing(val count: Int, val sample: List<String>) : InstalledTypeVerdict

    /** The database carries every name the stylesheet declares. */
    data object Current : InstalledTypeVerdict

    /** The database could not be judged: no readable `types.dat`, or a format version this build does not read. */
    data object Unknown : InstalledTypeVerdict
}
