package com.naviveylin.architecture

/**
 * The rules a declaration row answers rather than a file's imports (change `package-structure-rules-and-suite`,
 * task 1.7; change `package-structure-completion`, tasks 2.2 and 2.3; spec `package-structure` — "a platform
 * package mirrors a feature", "shell is the only kind that hosts several features", "a row's extent is bounded"
 * and "an interface is a port").
 *
 * Three of the five judge rows and two judge files, which is why a row rule's finding carries a row as its
 * subject: a `platform` row whose `feature/<name>` is not declared is one finding about the package, not one
 * finding per file. That granularity is what lets the day-one declaration be counted — a per-file mirror rule
 * needs an entry per file of every unmirrored platform package, 149 of them against 7 rows today.
 *
 * The mirror pairs by **name**, not by path: `platform/<name>` ↔ `feature/<name>`. A row whose package is not
 * `…platform.<name>` is a platform package before the rename, and a `feature` row whose package is not
 * `…feature.<name>` does not mirror a platform row — which is exactly the day-one state, where no package carries
 * either prefix.
 */
object DeclarationRules {

    /** The rules this object evaluates, in report order; the green run counts them with [LayerRules.ALL]. */
    val ALL: List<StructureRule> = listOf(
        StructureRule.MIRROR,
        StructureRule.PLATFORM_IMPORTS_SIBLING_PLATFORM,
        StructureRule.HOSTS_SEVERAL_FEATURES,
        StructureRule.ROW_EXTENT,
        StructureRule.INTERFACE_IS_A_PORT,
    )

    /**
     * The most production files one declared row may hold (spec `package-structure`, "A row's extent is
     * bounded"). The same figure the `package-extent` sensor row carries in `tools/sensors/sensors.json`, which
     * measures it between gate runs; the check is what makes it a rule. A row over it is exempted by a
     * row-subject entry in `architecture/baseline.tsv`, and that entry goes stale the moment the row measures at
     * or below this figure — so a grant cannot outlive the split it funded.
     */
    const val ROW_EXTENT_CEILING: Int = 15

    /** Every finding the declaration and the [files] carry, mirror rule first, then the file-level rules. */
    fun violations(
        declaration: StructureDeclaration,
        files: List<SourceFile>,
    ): List<StructureViolation> = mirrorFindings(declaration, files) +
        extentFindings(declaration, files) +
        interfaceFindings(declaration, files) +
        files.sortedBy { it.path }.flatMap { file -> declarationRuleFindings(declaration, file) }

    /**
     * A declared row holds at most [ROW_EXTENT_CEILING] production files, and the finding names the row, its
     * measured count and the ceiling.
     *
     * Production files only: a capability's tests outnumber its sources by design, and a ceiling counting them
     * would report the test suite's shape as a structural defect — the same scope [LayerRules] states for the
     * import rules, and the same one the `package-extent` sensor row measures.
     */
    private fun extentFindings(declaration: StructureDeclaration, files: List<SourceFile>): List<StructureViolation> {
        val production = files.filterNot { it.isTestSource }
        return declaration.rows
            .mapNotNull { row ->
                val count = production.count { it.packageName == row.packageName }
                if (count <= ROW_EXTENT_CEILING) {
                    null
                } else {
                    StructureViolation(
                        rule = StructureRule.ROW_EXTENT,
                        pointer = row.pointer,
                        subject = rowSubject(row),
                        message = "${StructureRule.ROW_EXTENT.id}: ${row.pointer} holds $count production files, " +
                            "over the ceiling of $ROW_EXTENT_CEILING — a row over the ceiling is a package that has " +
                            "not left its monolith, and a grant to exceed it belongs in $BASELINE_PATH",
                    )
                }
            }
    }

    /**
     * A Kotlin interface this project defines belongs in a `port` row: a `concept` or a `feature` row that
     * declares one fails, naming the file.
     *
     * `platform` and `shell` rows are exempt, and the exemption is the rule's rather than a baseline entry: a
     * framework callback interface (a `CarAppService`, a `SensorEventListener`) is the framework's shape, not a
     * port this project owns. Main sources only, for the reason [extentFindings] states and [LayerRules] gives:
     * a test fake declares the interface it stands in for, and the seam it stands in for is declared elsewhere.
     */
    private fun interfaceFindings(declaration: StructureDeclaration, files: List<SourceFile>): List<StructureViolation> =
        files
            .filter { !it.isTestSource && it.declaresInterface }
            .sortedBy { it.path }
            .mapNotNull { file ->
                val kind = declaration.kindOf(file.packageName)
                if (kind != CONCEPT && kind != FEATURE) {
                    null
                } else {
                    StructureViolation(
                        rule = StructureRule.INTERFACE_IS_A_PORT,
                        pointer = file.path,
                        message = "${StructureRule.INTERFACE_IS_A_PORT.id}: ${file.path} is declared '$kind' and " +
                            "declares a Kotlin interface — an interface is a seam another kind implements, so it " +
                            "belongs in a 'port' row",
                    )
                }
            }

    /** The subject a row-granularity finding carries, which is what a row-subject baseline entry addresses. */
    private fun rowSubject(row: DeclarationRow): String = BaselineEntry.ROW_PREFIX + row.module + "\t" + row.packageName

    /**
     * A `platform/<name>` row names a feature a `feature/<name>` row declares, and the package's files reach that
     * feature. The finding addresses the row: a reader fixes a row, and one entry exempts the whole package.
     *
     * A row whose package holds no file is silent here — [StructureRule.ROW_WITHOUT_PACKAGE] already refuses it,
     * and two findings for one row would cost two entries to exempt.
     */
    private fun mirrorFindings(declaration: StructureDeclaration, files: List<SourceFile>): List<StructureViolation> {
        val features = declaration.rows.filter { it.kind == FEATURE && it.feature != NO_FEATURE }
        return declaration.rows
            .filter { it.kind == PLATFORM && it.feature != NO_FEATURE }
            .mapNotNull { row ->
                val packageFiles = files.filter { it.packageName == row.packageName }
                val featureRows = features.filter { it.feature == row.feature && isMirrorNamed(it.packageName) }
                val reaches = packageFiles.any { file ->
                    file.imports.any { name -> featureRows.any { belongsTo(name, it.packageName) } }
                }
                when {
                    packageFiles.isEmpty() -> null
                    featureRows.isEmpty() -> mirrorViolation(
                        row,
                        "${StructureRule.MIRROR.id}: ${row.pointer} is declared 'platform' and names feature " +
                            "${row.feature}, and no row declares $FEATURE/${row.feature} — a platform package " +
                            "mirrors a feature",
                    )
                    !reaches -> mirrorViolation(
                        row,
                        "${StructureRule.MIRROR.id}: ${row.pointer} is declared 'platform' with feature " +
                            "${row.feature}, and no file of ${row.packageName} imports " +
                            "${featureRows.first().packageName} — a platform package mirrors a feature it reaches",
                    )
                    else -> null
                }
            }
    }

    private fun mirrorViolation(row: DeclarationRow, message: String): StructureViolation = StructureViolation(
        rule = StructureRule.MIRROR,
        pointer = row.pointer,
        message = message,
        subject = rowSubject(row),
    )

    /** The file-level declaration rules, by the kind the file's package is declared as. */
    private fun declarationRuleFindings(
        declaration: StructureDeclaration,
        file: SourceFile,
    ): List<StructureViolation> = when (declaration.kindOf(file.packageName)) {
        PLATFORM -> siblingPlatformFindings(declaration, file) + hostingFindings(declaration, file)
        null, SHELL -> emptyList()
        else -> hostingFindings(declaration, file)
    }

    /**
     * `platform/<name>` serves one feature: a file of such a package that reaches another `platform/<other>`
     * package fails. Both sides are read from the name shape, because that is what pairs a platform package with
     * its feature — a `ui.map` file reaching `ui.route` is not the pairing this rule is about, and reporting it
     * would name a structure a later task has yet to create.
     */
    private fun siblingPlatformFindings(
        declaration: StructureDeclaration,
        file: SourceFile,
    ): List<StructureViolation> {
        if (!isMirrorNamed(file.packageName)) return emptyList()
        return file.imports.mapNotNull { name ->
            val owner = declaration.rowOwning(name)
            when {
                owner == null || owner.kind != PLATFORM -> null
                !isMirrorNamed(owner.packageName) -> null
                owner.packageName == file.packageName -> null
                else -> StructureViolation(
                    rule = StructureRule.PLATFORM_IMPORTS_SIBLING_PLATFORM,
                    pointer = file.path,
                    message = "${file.path} is declared 'platform' and imports $name from the platform package " +
                        "${owner.packageName}, which '${StructureRule.PLATFORM_IMPORTS_SIBLING_PLATFORM.id}' " +
                        "forbids — a platform package mirrors its own feature",
                )
            }
        }
    }

    /**
     * `shell` is the only kind that hosts several features: a file of any other kind that names more than one
     * `feature/<name>` or more than one `platform/<name>` package fails, and the finding names them, so a reader
     * sees what to split.
     *
     * The count is over mirror-named packages for the reason [mirrorFindings] gives: the declaration has no
     * `feature/<name>` package before the migration, so a rule keyed on the name reports nothing until the pilot —
     * measured at this base, keying it on the declared kind instead would report 24 files (19 of them tests of one
     * platform package) whose split is the platform migration's task, not this one's.
     */
    private fun hostingFindings(
        declaration: StructureDeclaration,
        file: SourceFile,
    ): List<StructureViolation> {
        val kind = declaration.kindOf(file.packageName)
        val hosted = file.imports
            .mapNotNull { declaration.rowOwning(it) }
            .filter { it.packageName != file.packageName && it.feature != NO_FEATURE }
            .filter { isMirrorNamed(it.packageName) && (it.kind == FEATURE || it.kind == PLATFORM) }
            .map { it.packageName }
            .distinct()
            .sorted()
        if (hosted.size < 2) return emptyList()
        return listOf(
            StructureViolation(
                rule = StructureRule.HOSTS_SEVERAL_FEATURES,
                pointer = file.path,
                message = "${file.path} is declared '$kind' and names ${hosted.size} features " +
                    "(${hosted.joinToString(", ")}) — only 'shell' hosts several features, so this file " +
                    "belongs to '${StructureRule.HOSTS_SEVERAL_FEATURES.id}'",
            ),
        )
    }

    private fun belongsTo(importName: String, packageName: String): Boolean =
        importName == packageName || importName.startsWith("$packageName.")

    /**
     * Whether [packageName] is named `<kind>.<name>` — the shape the mirror pairs, so `com.naviveylin.platform.map`
     * is a `platform/map` package while `com.naviveylin.navigation` is not a `feature/navigation` one.
     */
    private fun isMirrorNamed(packageName: String): Boolean {
        val segments = packageName.split('.')
        return segments.size >= 2 && (segments[segments.size - 2] == FEATURE || segments[segments.size - 2] == PLATFORM)
    }

    private const val CONCEPT = "concept"
    private const val FEATURE = "feature"
    private const val PLATFORM = "platform"
    private const val SHELL = "shell"
    private const val NO_FEATURE = "-"
}