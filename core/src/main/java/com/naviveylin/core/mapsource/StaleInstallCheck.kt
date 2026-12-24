package com.naviveylin.core.mapsource

import java.nio.file.Path
import com.naviveylin.core.mapsource.port.InstalledTypeVerdict

/**
 * Compares an installed database's type names with the names the bundled stylesheet declares.
 *
 * Both halves are reads of files that are already on disk, so the answer is computed when it is
 * asked for and nothing is persisted (design D2): a re-download changes the answer with no cache to
 * invalidate.
 */
object StaleInstallCheck {

    /** How many missing names a [InstalledTypeVerdict.Missing] carries beside its count. */
    const val SAMPLE_SIZE = 5

    /**
     * Judge the database in [databaseDirectory] against [declaredNames].
     *
     * @param databaseDirectory the installed database's directory, which holds `types.dat`
     * @param declaredNames the names the bundled stylesheet declares, or null when the stylesheet
     *        could not be read
     * @param expectedFormatVersion the data format version this build reads
     */
    fun of(
        databaseDirectory: Path,
        declaredNames: Set<String>?,
        expectedFormatVersion: Int
    ): InstalledTypeVerdict {
        if (declaredNames == null) {
            return InstalledTypeVerdict.Unknown
        }
        val carried = TypeConfigNames.readNames(
            databaseDirectory.resolve(TypeConfigNames.TYPES_FILE_NAME),
            expectedFormatVersion
        ) ?: return InstalledTypeVerdict.Unknown

        val missing = declaredNames - carried
        return if (missing.isEmpty()) {
            InstalledTypeVerdict.Current
        } else {
            InstalledTypeVerdict.Missing(missing.size, missing.sorted().take(SAMPLE_SIZE))
        }
    }
}
