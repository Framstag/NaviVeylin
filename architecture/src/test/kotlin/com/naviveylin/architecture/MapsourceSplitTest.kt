package com.naviveylin.architecture

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Item #1635 (change `mapsource-package-split`): the `com.naviveylin.core.mapsource` package is split into its
 * feature row and a port row, the port interfaces and their vocabulary move to `core.mapsource.port`, and the
 * baseline grants the feature row carried are retired.
 */
class MapsourceSplitTest {

    @Test
    fun mapsourceSplitRetiresItsBaselineGrant() {
        val declaration = StructureDeclaration.parse(ProjectRoot.declarationText())
        val baseline = Baseline.parse(ProjectSources.baselineText())

        val port = declaration.rowFor("com.naviveylin.core.mapsource.port")
        assertNotNull("the mapsource port row must be declared in $DECLARATION_PATH", port)
        assertEquals("the mapsource port package must be a port row", "port", port!!.kind)

        val feature = declaration.rowFor("com.naviveylin.core.mapsource")
        assertNotNull("the mapsource feature row must remain declared in $DECLARATION_PATH", feature)

        val grants = baseline.entries.filter { it.file.contains("com.naviveylin.core.mapsource") }
        assertTrue("the split must retire every mapsource baseline grant, found: $grants", grants.isEmpty())

        val production = ProjectSources.sourceFiles()
            .filter { it.packageName == "com.naviveylin.core.mapsource" && !it.isTestSource }
        assertTrue(
            "the mapsource row must fit the ${DeclarationRules.ROW_EXTENT_CEILING}-file ceiling, measured " +
                "${production.size}",
            production.size <= DeclarationRules.ROW_EXTENT_CEILING,
        )
    }
}
