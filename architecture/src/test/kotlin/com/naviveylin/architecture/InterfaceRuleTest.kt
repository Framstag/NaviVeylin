package com.naviveylin.architecture

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * An interface is a port (change `package-structure-completion`, task 2.3; spec `package-structure` — "An
 * interface is a port, so a concept or feature row does not declare one"): a `concept` or `feature` row
 * declaring a Kotlin interface fails naming the file, the same interface declared by a `port` row passes, and a
 * framework callback interface in a `platform` row is the framework's shape rather than a violation.
 *
 * Every fixture declares only the rows its files fill: a declared row whose package the tree lacks is its own
 * violation (`row-names-a-package-the-tree-lacks`), and a fixture is not the place to re-test that.
 */
class InterfaceRuleTest {

    private val concept = declarationOf("core\tcom.naviveylin.core\tconcept\t-\t-")
    private val feature = declarationOf("core\tcom.naviveylin.feature.search\tfeature\tsearch\tcore")
    private val port = declarationOf("core\tcom.naviveylin.core.port\tport\t-\tconcept")
    private val platform = declarationOf("core\tcom.naviveylin.core.platform\tplatform\t-\tconcept")

    @Test
    fun aConceptRowDeclaringAnInterfaceFails() {
        val report = reportOf(concept, SourceFile(SEAM, "com.naviveylin.core", declaresInterface = true))

        assertFalse("a concept row must not declare an interface: ${report.summary()}", report.passed)
        assertTrue("the finding must name the file: ${report.summary()}", report.summary().contains(SEAM))
        assertTrue(
            "the finding must name the kind: ${report.summary()}",
            report.summary().contains("is declared 'concept'"),
        )
        assertTrue(
            "the finding must carry the rule id: ${report.summary()}",
            report.summary().contains(StructureRule.INTERFACE_IS_A_PORT.id),
        )
    }

    @Test
    fun aFeatureRowDeclaringAnInterfaceFails() {
        val report = reportOf(
            feature,
            SourceFile(
                "core/src/main/java/com/naviveylin/feature/search/SearchGate.kt",
                "com.naviveylin.feature.search",
                declaresInterface = true,
            ),
        )

        assertFalse("a feature row must not declare an interface: ${report.summary()}", report.passed)
        assertTrue(
            "the finding must name the feature row's file: ${report.summary()}",
            report.summary().contains("is declared 'feature'"),
        )
    }

    @Test
    fun aPortRowDeclaringTheSameInterfacePasses() {
        val report = reportOf(
            port,
            SourceFile(
                "core/src/main/java/com/naviveylin/core/port/Seam.kt",
                "com.naviveylin.core.port",
                declaresInterface = true,
            ),
        )

        assertTrue("a port row is where the seam belongs: ${report.summary()}", report.passed)
    }

    @Test
    fun aPlatformRowDeclaringACallbackInterfacePasses() {
        val report = reportOf(
            platform,
            SourceFile(
                "core/src/main/java/com/naviveylin/core/platform/CarCallback.kt",
                "com.naviveylin.core.platform",
                declaresInterface = true,
            ),
        )

        assertTrue(
            "a framework callback interface is the framework's shape: ${report.summary()}",
            report.passed,
        )
    }

    /**
     * Main sources only, as the extent rule and the layer rules are: a test fake declares the interface it stands
     * in for, and the seam it stands in for is declared in the main sources of a `port` row.
     */
    @Test
    fun aTestFakeUnderAConceptRowPasses() {
        val report = reportOf(
            concept,
            SourceFile(
                "core/src/main/java/com/naviveylin/core/Seam.kt",
                "com.naviveylin.core",
            ),
            SourceFile(
                "core/src/test/java/com/naviveylin/core/FakeSeam.kt",
                "com.naviveylin.core",
                declaresInterface = true,
            ),
        )

        assertTrue("a test fake is not a seam the tree ships: ${report.summary()}", report.passed)
    }

    /**
     * `fun interface` is not a port, a nested declaration counts, and a commented one does not: the scan reads
     * the source line by line rather than looking for the word anywhere in the file.
     */
    @Test
    fun aFunInterfaceUnderAConceptRowPasses() {
        val report = reportOf(
            concept,
            SourceFile(
                "core/src/main/java/com/naviveylin/core/StringResolver.kt",
                "com.naviveylin.core",
                declaresInterface = ProjectSources.declaresInterface("fun interface StringResolver {\n    fun resolve(): String\n}\n"),
            ),
        )

        assertTrue("a fun interface is a named function type, not a port: ${report.summary()}", report.passed)

        assertFalse(
            "a fun interface is a named function type, not a port",
            ProjectSources.declaresInterface("fun interface StringResolver {\n    fun resolve(): String\n}\n"),
        )
        assertTrue(
            "a plain interface is a port",
            ProjectSources.declaresInterface("interface SearchGate {\n    fun allows(): Boolean\n}\n"),
        )
        assertTrue(
            "a nested declaration is still a seam",
            ProjectSources.declaresInterface("class Holder {\n    interface Seam\n}\n"),
        )
        assertTrue(
            "an expect interface is a declaration",
            ProjectSources.declaresInterface("internal expect interface Clock\n"),
        )
        assertFalse(
            "a commented-out interface is not a declaration",
            ProjectSources.declaresInterface("// interface Seam\nclass Holder\n"),
        )
        assertFalse(
            "a KDoc mention is not a declaration",
            ProjectSources.declaresInterface("/**\n * interface Seam is what this implements\n */\nclass Holder : Seam\n"),
        )
        assertFalse(
            "a class implementing an interface is not declaring one",
            ProjectSources.declaresInterface("class Holder : Seam {\n    override fun allows() = true\n}\n"),
        )
    }

    /** One finding per file, and a file declaring two interfaces is still one file to move. */
    @Test
    fun oneFindingPerFile() {
        val report = reportOf(concept, SourceFile(SEAM, "com.naviveylin.core", declaresInterface = true))

        assertEquals("one finding per file", 1, report.violations.size)
    }

    private fun declarationOf(vararg rows: String): StructureDeclaration =
        StructureDeclaration.parse("# test declaration\n" + rows.joinToString("\n") + "\n")

    private fun reportOf(declaration: StructureDeclaration, vararg files: SourceFile): StructureReport =
        StructureReport.of(declaration, files.toList(), Baseline(emptyList()))

    private companion object {
        const val SEAM = "core/src/main/java/com/naviveylin/core/Seam.kt"
    }
}
