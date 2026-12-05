package com.naviveylin.platform.about

import android.content.Context
import com.naviveylin.feature.about.LicenseInventory
import com.naviveylin.feature.about.LicenseInventorySource
import com.naviveylin.feature.about.parseLicenseInventory
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/**
 * Reads the inventory from the APK's assets, where
 * `generateLicenseAssets<Variant>` wrote it.
 *
 * Asset reads are blocking IO, so every access runs on [ioDispatcher]
 * (`guidelines/Design.md` §4).
 */
class AssetLicenseInventorySource(
    private val context: Context,
    private val ioDispatcher: kotlinx.coroutines.CoroutineDispatcher = Dispatchers.IO,
) : LicenseInventorySource {

    override suspend fun loadInventory(): LicenseInventory = withContext(ioDispatcher) {
        val json = context.assets.open(INVENTORY_ASSET).use { it.readBytes().decodeToString() }
        parseLicenseInventory(json)
    }

    override suspend fun loadText(fileName: String): String = withContext(ioDispatcher) {
        context.assets.open("$TEXT_ASSET_ROOT/$fileName").use { it.readBytes().decodeToString() }
    }

    companion object {
        const val INVENTORY_ASSET = "licenses/dependencies.json"
        const val TEXT_ASSET_ROOT = "licenses/texts"
    }
}
