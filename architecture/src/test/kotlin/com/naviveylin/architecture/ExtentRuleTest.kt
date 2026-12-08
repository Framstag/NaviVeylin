package com.naviveylin.architecture

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * A row's extent is bounded (change `package-structure-completion`, task 2.2; spec `package-structure` — "A
 * row's extent is bounded, and the grant to exceed it cannot outlive a split"): a declared row over the ceiling
 * fails naming the row, its measured count and the ceiling, and a row at the ceiling is not over it.
 */
class ExtentRuleTest {

    @Test
    fun aRowOverTheCeilingFails() {
        val declaration = StructureDeclaration.parse(
            "# test declaration\n" +
                "app\tcom.naviveylin.concept\tconcept\t-\t-\n" +
                "app\tcom.naviveylin.platform.big\tplatform\t-\t-\n",
        )
        val over = packageOf("com.naviveylin.platform.big", files = CEILING + 1)
        val at = packageOf("com.naviveylin.concept", files = CEILING)

        val report = StructureReport.of(declaration, over + at, Baseline(emptyList()))

        assertFalse("a row over the ceiling must fail: ${report.summary()}", report.passed)
        assertTrue(
            "the finding must name the row: ${report.summary()}",
            report.summary().contains("com.naviveylin.platform.big"),
        )
        assertTrue(
            "the finding must name the measured count: ${report.summary()}",
            report.summary().contains("holds ${CEILING + 1} production files"),
        )
        assertTrue(
            "the finding must name the ceiling: ${report.summary()}",
            report.summary().contains("over the ceiling of $CEILING"),
        )
        assertTrue(
            "the finding must carry the rule id: ${report.summary()}",
            report.summary().contains(StructureRule.ROW_EXTENT.id),
        )
        assertEquals(
            "the report must state the extent it measured: ${report.summary()}",
            "${CEILING + 1}",
            extentFigure(report),
        )

        val green = StructureReport.of(
            StructureDeclaration.parse("# test declaration\napp\tcom.naviveylin.concept\tconcept\t-\t-\n"),
            at,
            Baseline(emptyList()),
        )
        assertTrue(
            "a row at the ceiling is not over it: ${green.summary()}",
            green.passed,
        )
    }

    /**
     * The count is production files: a capability's tests outnumber its sources by design, so twenty test files
     * under a four-file package are not an extent — the same scope the `package-extent` sensor row measures.
     */
    @Test
    fun testSourcesAreNotAnExtent() {
        val declaration = StructureDeclaration.parse("# test declaration\napp\tcom.naviveylin.concept\tconcept\t-\t-\n")
        val files = packageOf("com.naviveylin.concept", files = 4) +
            packageOf("com.naviveylin.concept", files = CEILING * 2, test = true)

        val report = StructureReport.of(declaration, files, Baseline(emptyList()))

        assertTrue("a package's tests are not its extent: ${report.summary()}", report.passed)
        assertEquals(
            "the report must state the production extent: ${report.summary()}",
            "4",
            extentFigure(report),
        )
    }

    /** The figures line is the summary's first line, so the violations below it are not read as figures. */
    private fun extentFigure(report: StructureReport): String =
        report.summary().lineSequence().first().substringAfter("extent=")

    private fun packageOf(packageName: String, files: Int, test: Boolean = false): List<SourceFile> {
        val root = if (test) "app/src/test/java/" else "app/src/main/java/"
        val directory = root + packageName.replace('.', '/') + "/"
        return (1..files).map { index ->
            SourceFile(path = "$directory/File$index.kt", packageName = packageName)
        }
    }

    private companion object {
        val CEILING = DeclarationRules.ROW_EXTENT_CEILING
    }
}
