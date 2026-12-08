package com.framstag.libosmscout.client;

import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.file.Files;
import java.nio.file.Path;

/**
 * The tar.gz reader the basemap installer uses: one gzip stream, the tar headers it carries and the plain
 * streams the archive format needs. Extracted from `BasemapManager` unchanged, so its two tests still call it
 * by name.
 */
final class TarGz {

    private TarGz() {
    }

    /**
     * Extract a tar.gz file to a target directory.
     * Implements simple tar extraction using GZIPInputStream and manual tar header parsing.
     *
     * @param tarGzFile path to the tar.gz file
     * @param targetDir directory to extract into
     * @throws IOException on I/O error or invalid tar format
     */
    public static void extractTarGz(Path tarGzFile, Path targetDir) throws IOException {
        Files.createDirectories(targetDir);

        try (InputStream fis = Files.newInputStream(tarGzFile);
             java.util.zip.GZIPInputStream gzis = new java.util.zip.GZIPInputStream(fis)) {

            byte[] header = new byte[512];
            while (true) {
                int read = readFully(gzis, header, 0, 512);
                if (read < 512) break; // End of archive
                if (read == 0) break;

                // Check if we've hit the end-of-archive marker (two zero blocks)
                boolean allZero = true;
                for (int i = 0; i < 512; i++) {
                    if (header[i] != 0) { allZero = false; break; }
                }
                if (allZero) {
                    // Skip the second zero block
                    readFully(gzis, header, 0, 512);
                    break;
                }

                // Parse tar header
                // name: bytes 0-99
                // size: bytes 124-135 (octal)
                // typeflag: byte 156
                String name = parseTarName(header);
                long size = parseTarSize(header);
                int typeFlag = header[156] & 0xFF;

                // Sanitize path (prevent directory traversal)
                Path entryPath = targetDir.resolve(name).normalize();
                if (!entryPath.startsWith(targetDir)) {
                    throw new IOException("Invalid tar entry path: " + name);
                }

                if (typeFlag == '5' || name.endsWith("/")) {
                    // Directory
                    Files.createDirectories(entryPath);
                } else {
                    // File
                    Files.createDirectories(entryPath.getParent());
                    try (OutputStream out = Files.newOutputStream(entryPath)) {
                        long remaining = size;
                        byte[] dataBuf = new byte[8192];
                        while (remaining > 0) {
                            int toRead = (int) Math.min(dataBuf.length, remaining);
                            int dataRead = readFully(gzis, dataBuf, 0, toRead);
                            if (dataRead <= 0) break;
                            out.write(dataBuf, 0, dataRead);
                            remaining -= dataRead;
                        }
                    }
                }

                // Skip padding to 512-byte boundary
                long padding = (512 - (size % 512)) % 512;
                while (padding > 0) {
                    long skipped = gzis.skip(padding);
                    if (skipped <= 0) break;
                    padding -= skipped;
                }
            }
        }
    }

    /**
     * Parse file name from tar header (prefix + name fields).
     *
     * @param header 512-byte tar header block
     * @return file name extracted from the header
     */
    private static String parseTarName(byte[] header) {
        // Prefix (bytes 345-500) + name (bytes 0-99)
        StringBuilder sb = new StringBuilder();
        boolean hasPrefix = false;
        for (int i = 345; i < 500 && i < header.length; i++) {
            if (header[i] == 0) break;
            sb.append((char) (header[i] & 0xFF));
            hasPrefix = true;
        }
        if (hasPrefix) {
            sb.append('/');
        }
        for (int i = 0; i < 100; i++) {
            if (header[i] == 0) break;
            sb.append((char) (header[i] & 0xFF));
        }
        return sb.toString();
    }

    /**
     * Parse file size from tar header (bytes 124-135, octal).
     *
     * @param header 512-byte tar header block
     * @return file size in bytes
     */
    private static long parseTarSize(byte[] header) {
        // Size field: bytes 124-135, octal ASCII
        long size = 0;
        for (int i = 124; i < 136 && i < header.length; i++) {
            byte b = header[i];
            if (b == 0 || b == ' ') break;
            if (b >= '0' && b <= '7') {
                size = (size << 3) | (b - '0');
            }
        }
        return size;
    }

    /**
     * Read exactly len bytes from stream, or fewer at EOF.
     *
     * @param in     input stream to read from
     * @param buf    destination buffer
     * @param offset offset into buffer
     * @param len    number of bytes to read
     * @return number of bytes actually read, or 0 at EOF
     * @throws IOException on I/O error
     */
    private static int readFully(InputStream in, byte[] buf, int offset, int len) throws IOException {
        int total = 0;
        while (total < len) {
            int read = in.read(buf, offset + total, len - total);
            if (read < 0) break;
            total += read;
        }
        return total;
    }

}
