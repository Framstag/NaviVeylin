package com.naviveylin.architecture

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The report a passing run prints (change `package-structure-as-five-kinds`, task 1.8; spec
 * `architecture-test-suite` — "A green run reports what it verified"): the declaration rows read, the source
 * files classified, the exemptions still outstanding and the rules evaluated, so a run that verified nothing
 * cannot pass silently.
 */
class StructureReportTest {

    @Test
    fun greenRunPrintsFigures() {
        val declaration = StructureDeclaration.parse(ProjectRoot.declarationText())
        val report = StructureReport.of(
            declaration,
            ProjectSources.sourceFiles(),
            Baseline.parse(ProjectSources.baselineText()),
        )

        assertTrue("the project's own tree must pass the check: ${report.summary()}", report.passed)
        // 68: the vehicle-energy-profile change (item #1785) added the com.naviveylin.core.vehicle row.
        assertEquals("every declaration row must be read: ${report.summary()}", 68, report.rows)
        assertEquals(
            "every main and test source file of the three modules must be classified: ${report.summary()}",
            ProjectSources.sourceFiles().size,
            report.files,
        )
        assertEquals(
            "the six interfaces a feature still owns must be counted as " +
                "outstanding exemptions: ${report.summary()}",
            6,
            report.exemptions,
        )
        assertEquals(
            "every rule the check evaluates must be counted: ${report.summary()}",
            StructureRules.ALL.size,
            report.rules,
        )
        assertTrue(
            "the green run must state its five figures: ${report.summary()}",
            report.summary().contains(
                "rows=${report.rows} files=${report.files} exemptions=${report.exemptions} " +
                    "rules=${report.rules} extent=${report.extent}",
            ),
        )
    }

    /**
     * The classified file count is the source set's, never a number written into this file (issue #1340): a literal
     * reddened `:architecture:test` on CI run 48990106472 with `expected:<923> but was:<921>` while the tree passed
     * the check, and from the commit that moved the tree a real refusal read exactly like a stale figure. This case
     * reads the case above and refuses both shapes, so the repair cannot drift back into a typed tree size.
     */
    @Test
    fun theClassifiedFileCountIsNotPinnedToTheTree() {
        val source = ProjectRoot.resolve(
            "architecture/src/test/kotlin/com/naviveylin/architecture/StructureReportTest.kt",
        ).readText()
        // A figure a comment records is the run's own record, not an expectation: the guard reads the case's code.
        val code = source.lineSequence()
            .filterNot { line ->
                val trimmed = line.trimStart()
                trimmed.startsWith("*") || trimmed.startsWith("/*") || trimmed.startsWith("//")
            }
            .joinToString("\n")

        assertFalse(
            "the classified file count must be derived from the source set, never compared against a literal: " +
                "a number here reddens the suite on the commit that adds or removes a source file",
            Regex("""\b\d+\s*,\s*report\.files""").containsMatchIn(code),
        )
        assertFalse(
            "the expected summary must state the report's own figures, never a literal file count: " +
                "a number here reddens the suite on the commit that adds or removes a source file",
            Regex("""files=\d+""").containsMatchIn(code),
        )
    }

    /**
     * The figures are the tree's, not those of a copy of the tree: Konsist's project scope descends into every
     * directory under the root that carries no `.git`, so a loop item's scratch tree and any other nested copy of
     * `app/src/main/java/…` reach the check as source files of this project. Measured 2026-11-14 in the main
     * checkout, whose `.pi/issue-loop/items/839/scratch/fx` held 2 285 such files: `files=2623` against the tree's
     * 338, and `app/src/main/java/com/example/data/Basemap.kt` — a path no module of this tree has — reported as a
     * default-deny violation, so a baselined tree read red for a file it does not carry.
     */
    @Test
    fun aNestedCopyOfASourceRootIsNotTheTree() {
        val root = ProjectRoot.dir.absolutePath.replace('\\', '/').trimEnd('/')
        val treeFile = "app/src/main/java/com/naviveylin/core/MapRenderUtil.kt"

        listOf(
            ".pi/issue-loop/items/839/scratch/fx",
            ".pi/worktrees/loop",
            ".agents/skills/example",
        ).forEach { copy ->
            assertNull(
                "$root/$copy/$treeFile is a copy of the tree's source root, not a file of the tree",
                ProjectSources.projectRelative("$root/$copy/$treeFile"),
            )
        }

        assertEquals(
            "the tree's own file is a file of the tree",
            treeFile,
            ProjectSources.projectRelative("$root/$treeFile"),
        )
        assertEquals(
            "a path Konsist reports relative to the project root is a file of the tree",
            treeFile,
            ProjectSources.projectRelative(treeFile),
        )
    }
}
