package com.naviveylin.build.dex

import java.io.File
import java.util.zip.ZipFile

/**
 * Release DEX size gate (spec: `release-dex-requirement` — Release bundles refuse DEX above
 * the Play threshold).
 *
 * A release Android App Bundle packages compiled bytecode as `*.dex` entries; the Play rule
 * bounds their total *uncompressed* size per bundle (flavor) at `MAX_DEX_BYTES`. The gate reads
 * the AAB as a zip, sums the uncompressed sizes of the dex entries, and refuses one above the
 * threshold, naming the flavor, the measured bytes and the threshold.
 */
object DexSizeGate {

    /** Play's packaged-DEX limit for the release bundle exemption; bytes, not MiB. */
    const val MAX_DEX_BYTES: Long = 10_000_000L

    data class Measurement(val flavor: String, val dexBytes: Long)

    /** Sums the uncompressed `*.dex` entry sizes inside [aab]; a bundle with no dex is an error. */
    fun measure(aab: File): Long {
        require(aab.isFile) { "release bundle not found: ${aab.path}" }
        var total = 0L
        var dexEntries = 0
        ZipFile(aab).use { zip ->
            val entries = zip.entries()
            while (entries.hasMoreElements()) {
                val entry = entries.nextElement()
                if (!entry.isDirectory && entry.name.endsWith(".dex")) {
                    total += entry.size.coerceAtLeast(0L)
                    dexEntries++
                }
            }
        }
        require(dexEntries > 0) {
            "release bundle ${aab.name} contains no *.dex entry — refusing to pass an unmeasured bundle"
        }
        return total
    }

    /**
     * Measures [aab] for [flavor] and refuses it when the packaged DEX exceeds [threshold].
     *
     * @throws IllegalArgumentException when the bundle has no DEX entry or exceeds [threshold]
     */
    fun check(
        flavor: String,
        aab: File,
        threshold: Long = MAX_DEX_BYTES
    ): Measurement {
        val dexBytes = measure(aab)
        require(dexBytes <= threshold) {
            "Release DEX too large for flavor '$flavor': measured $dexBytes bytes, " +
                "threshold $threshold bytes (Play 10 MB DEX requirement)"
        }
        return Measurement(flavor, dexBytes)
    }
}
