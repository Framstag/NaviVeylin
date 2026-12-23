package com.naviveylin.build.dex

import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.io.FileOutputStream
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream

/**
 * Tests for the release DEX size gate (spec: `release-dex-requirement`).
 *
 * Each AAB is a synthetic zip: the gate only reads the central directory's uncompressed
 * sizes for entries ending in `.dex`, so the payload bytes are padding, not real bytecode.
 */
class DexSizeGateTest {

    @get:Rule
    val temp = TemporaryFolder()

    private fun aab(name: String, entries: Map<String, Int>): File {
        val file = File(temp.root, name)
        ZipOutputStream(FileOutputStream(file)).use { zip ->
            entries.forEach { (entryName, bytes) ->
                zip.putNextEntry(ZipEntry(entryName))
                val chunk = ByteArray(64 * 1024)
                var remaining = bytes
                while (remaining > 0) {
                    val n = minOf(chunk.size, remaining)
                    zip.write(chunk, 0, n)
                    remaining -= n
                }
                zip.closeEntry()
            }
        }
        return file
    }

    @Test
    fun overThresholdIsRefused() {
        val bundle = aab(
            "over.aab",
            mapOf("base/dex/classes.dex" to (DexSizeGate.MAX_DEX_BYTES + 1).toInt())
        )

        val error = assertThrows(IllegalArgumentException::class.java) {
            DexSizeGate.check("mobile", bundle)
        }

        val message = error.message.orEmpty()
        assertTrue("names the flavor: $message", message.contains("mobile"))
        assertTrue("names the measured bytes: $message", message.contains("10000001"))
        assertTrue("names the threshold: $message", message.contains("10000000"))
    }

    @Test
    fun eachFlavorIsMeasuredSeparately() {
        val mobile = aab("mobile.aab", mapOf("base/dex/classes.dex" to 6_000_000))
        val automotive = aab("automotive.aab", mapOf("base/dex/classes.dex" to 6_000_000))

        val mobileResult = DexSizeGate.check("mobile", mobile)
        val automotiveResult = DexSizeGate.check("automotive", automotive)

        assertEquals("mobile", mobileResult.flavor)
        assertEquals(6_000_000L, mobileResult.dexBytes)
        assertEquals("automotive", automotiveResult.flavor)
        assertEquals(6_000_000L, automotiveResult.dexBytes)
        assertTrue(
            "combined bytes exceed the threshold but each flavor is on its own total",
            mobileResult.dexBytes + automotiveResult.dexBytes > DexSizeGate.MAX_DEX_BYTES
        )
    }

    @Test
    fun underThresholdPassesWithByteCount() {
        val bundle = aab(
            "under.aab",
            mapOf(
                "base/dex/classes.dex" to 4_000_000,
                "base/dex/classes2.dex" to 1_000_000,
                "base/res/raw/not-dex.bin" to 2_000_000
            )
        )

        val result = DexSizeGate.check("mobile", bundle)

        assertEquals("only *.dex entries count", 5_000_000L, result.dexBytes)
        assertEquals("mobile", result.flavor)
    }

    @Test
    fun bundleWithoutDexIsAnError() {
        val bundle = aab(
            "nodex.aab",
            mapOf(
                "base/manifest/AndroidManifest.xml" to 64,
                "base/resources.pb" to 128
            )
        )

        val error = assertThrows(IllegalArgumentException::class.java) {
            DexSizeGate.check("mobile", bundle)
        }
        assertTrue(
            "reports the missing DEX entry: ${error.message}",
            error.message.orEmpty().contains(".dex")
        )
    }
}
