package com.naviveylin.architecture

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Item #1657 (change `fix-issue-1657-app-the-search-and-address-domain-leaves`): the search-and-address
 * domain leaves `com.naviveylin.data` for its own declared platform package,
 * `com.naviveylin.searchaddress`, and the structure check stays green on the tree it describes.
 */
class DataSearchAddressSplitTest {

    private val movedFiles = listOf(
        "SearchHistoryRepository.kt",
        "StructuredAddressSearch.kt",
        "AddressParser.kt",
        "AddressBookResolver.kt",
        "AddressBookRationaleStore.kt",
        "ContactsRepository.kt",
    )

    @Test
    fun searchAddressDomainLeavesDataForItsOwnDeclaredPackage() {
        val declaration = StructureDeclaration.parse(ProjectRoot.declarationText())
        val row = declaration.rowFor("com.naviveylin.searchaddress")
        assertNotNull("the search-and-address domain must declare its own package row in $DECLARATION_PATH", row)
        assertEquals("the search-and-address row is the platform half (Android and libosmscout)", "platform", row!!.kind)
        assertEquals("the search-and-address row names no feature", "-", row.feature)

        val files = ProjectSources.sourceFiles()
        val production = files.filter { !it.isTestSource }
        for (name in movedFiles) {
            val path = "app/src/main/java/com/naviveylin/searchaddress/$name"
            val source = production.firstOrNull { it.path == path }
            assertNotNull("the search-and-address file must sit in its declared package: $path", source)
            assertEquals(
                "$path must declare package com.naviveylin.searchaddress",
                "com.naviveylin.searchaddress",
                source!!.packageName,
            )
        }
        val staleData = production.filter {
            it.packageName == "com.naviveylin.data" && it.path.substringAfterLast('/') in movedFiles
        }
        assertTrue(
            "the six search-and-address files must leave com.naviveylin.data, found: $staleData",
            staleData.isEmpty(),
        )
        assertEquals(
            "the search-and-address row holds exactly the six moved production files",
            movedFiles.size,
            production.count { it.packageName == "com.naviveylin.searchaddress" },
        )
        assertEquals(
            "com.naviveylin.data must hold 10 production files after the settings split",
            10,
            production.count { it.packageName == "com.naviveylin.data" },
        )
        val report = StructureReport.of(
            declaration,
            files,
            Baseline.parse(ProjectSources.baselineText()),
        )
        assertTrue(
            "the green structure report must pass on the tree the split describes: ${report.summary()}",
            report.passed,
        )
    }
}
