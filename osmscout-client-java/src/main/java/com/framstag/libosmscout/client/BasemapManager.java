package com.framstag.libosmscout.client;

import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URI;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.List;
import java.util.Locale;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Manager for discovering, downloading, and managing the world basemap.
 * <p>
 * The basemap is a special world-wide map (borders, country names, coastlines)
 * hosted on the map provider's server at {@code {baseUri}/basemap/}. It is not
 * listed in the standard map JSON listing and is distributed as tar.gz archives.
 * <p>
 * Android port of the upstream JavaScout {@code BasemapManager}: uses
 * {@link HttpURLConnection} instead of {@code java.net.http.HttpClient}
 * (no desugaring dependency, see map-download-infrastructure spec) and tracks
 * active downloads for real cancellation.
 */
public class BasemapManager {

    /** Well-known basemap path segment on the provider server. */
    public static final String BASEMAP_PATH = "basemap";

    /** Subdirectory name under the maps directory where basemap is stored. */
    public static final String BASEMAP_DIR_NAME = "basemap";

    /** The map provider whose server we probe for basemap archives. */
    private final MapProvider provider;

    /** Directory where downloaded maps (including basemap) are stored. */
    private final Path mapsDirectory;

    /** Active basemap downloads, keyed by cancellation handle. */
    private final List<ActiveDownload> activeDownloads = new CopyOnWriteArrayList<>();

    /**
     * Represents an available basemap archive on the server.
     */
    public static class BasemapArchive {
        /** Archive file name (e.g., "BaseMap-2026-02-23.tar.gz"). */
        private final String fileName;
        /** Archive size in bytes. */
        private final long sizeBytes;
        /** Last modified date from server. */
        private final LocalDateTime lastModified;

        /**
         * @param fileName     archive file name
         * @param sizeBytes    archive size in bytes
         * @param lastModified last modified date from server
         */
        BasemapArchive(String fileName, long sizeBytes, LocalDateTime lastModified) {
            this.fileName = fileName;
            this.sizeBytes = sizeBytes;
            this.lastModified = lastModified;
        }

        /**
         * @return archive file name (e.g., "BaseMap-2026-02-23.tar.gz")
         */
        public String getFileName() {
            return fileName;
        }

        /**
         * @return archive size in bytes
         */
        public long getSizeBytes() {
            return sizeBytes;
        }

        /**
         * @return last modified date from server
         */
        public LocalDateTime getLastModified() {
            return lastModified;
        }

        /**
         * @return human-readable size string
         */
        public String getSizeHuman() {
            if (sizeBytes < 1024) return sizeBytes + " B";
            if (sizeBytes < 1024 * 1024) return String.format(Locale.US, "%.0f KB", sizeBytes / 1024.0);
            if (sizeBytes < 1024 * 1024 * 1024) return String.format(Locale.US, "%.1f MB", sizeBytes / (1024.0 * 1024.0));
            return String.format(Locale.US, "%.2f GB", sizeBytes / (1024.0 * 1024.0 * 1024.0));
        }

        /**
         * @return true if this archive appears to be a "minimal" variant
         */
        public boolean isMinimal() {
            return fileName.toLowerCase().contains("minimal");
        }

        /**
         * @return a display label for this archive (variant, file name, size)
         */
        public String getLabel() {
            String variant = isMinimal() ? "Minimal" : "Full";
            return variant + " — " + fileName + " (" + getSizeHuman() + ")";
        }

        /**
         * @return version date encoded in the archive file name, or null if none
         */
        public LocalDate getVersionDate() {
            return parseVersionDate(fileName);
        }

        @Override
        public String toString() {
            return "BasemapArchive{name='" + fileName + "', size=" + getSizeHuman() + "}";
        }
    }

    /**
     * @param provider      the map provider whose server to probe
     * @param mapsDirectory the local directory where maps (including basemap) are stored
     */
    public BasemapManager(MapProvider provider, Path mapsDirectory) {
        this.provider = provider;
        this.mapsDirectory = mapsDirectory;
    }

    /**
     * @return the base URL for basemap archives on the provider server
     */
    public String getBasemapBaseUrl() {
        return provider.getUri() + "/" + BASEMAP_PATH + "/";
    }

    /**
     * @return the local directory where the basemap would be stored
     */
    public Path getBasemapDirectory() {
        return mapsDirectory.resolve(BASEMAP_DIR_NAME);
    }

    /**
     * Parse the version date encoded in an archive file name.
     * <p>
     * Supported naming patterns:
     * <ul>
     *   <li>new: {@code basemap-YYMMDD-dist.tar.gz} / {@code basemap-YYMMDD-minimal.tar.gz}</li>
     *   <li>legacy: {@code BaseMap-YYYY-MM-DD.tar.gz}</li>
     * </ul>
     *
     * @param fileName archive file name
     * @return version date, or null if the name encodes no date
     */
    public static LocalDate parseVersionDate(String fileName) {
        // New naming: basemap-YYMMDD[-variant].tar.gz
        Matcher yyMmDd = Pattern.compile("-(\\d{2})(\\d{2})(\\d{2})(?:[-.]|$)").matcher(fileName);
        if (yyMmDd.find()) {
            try {
                int year = 2000 + Integer.parseInt(yyMmDd.group(1));
                int month = Integer.parseInt(yyMmDd.group(2));
                int day = Integer.parseInt(yyMmDd.group(3));
                return LocalDate.of(year, month, day);
            } catch (java.time.DateTimeException e) {
                // fall through to legacy pattern
            }
        }
        // Legacy naming: BaseMap-YYYY-MM-DD.tar.gz
        Matcher yyyy = Pattern.compile("(\\d{4})-(\\d{2})-(\\d{2})").matcher(fileName);
        if (yyyy.find()) {
            try {
                return LocalDate.of(
                    Integer.parseInt(yyyy.group(1)),
                    Integer.parseInt(yyyy.group(2)),
                    Integer.parseInt(yyyy.group(3)));
            } catch (java.time.DateTimeException e) {
                // ignore
            }
        }
        return null;
    }

    /**
     * Probe the provider server for available basemap archives.
     * <p>
     * Fetches the HTML directory listing at {@code {baseUri}/basemap/} and
     * parses it for tar.gz file entries. Failures are silent (basemap is
     * optional) but logged for debugging.
     *
     * @return list of available basemap archives, empty if none found or error
     */
    public List<BasemapArchive> fetchAvailableBasemaps() {
        HttpURLConnection conn = null;
        try {
            String urlStr = getBasemapBaseUrl();
            conn = (HttpURLConnection) URI.create(urlStr).toURL().openConnection();
            conn.setRequestMethod("GET");
            conn.setConnectTimeout(15000);
            conn.setReadTimeout(15000);

            int status = conn.getResponseCode();
            if (status / 100 != 2) {
                System.err.println("[BasemapManager] Server returned " + status + " for " + urlStr);
                return List.of();
            }

            String body = new String(conn.getInputStream().readAllBytes());
            return BasemapListingParser.parseDirectoryListing(body);
        } catch (Exception e) {
            System.err.println("[BasemapManager] Error probing basemap at " + getBasemapBaseUrl() + ": " + e.getMessage());
            return List.of();
        } finally {
            if (conn != null) {
                conn.disconnect();
            }
        }
    }

    /**
     * Get the latest (newest) basemap archive from the server.
     *
     * @return the newest archive, or null if none available
     */
    public BasemapArchive getLatestBasemap() {
        List<BasemapArchive> available = fetchAvailableBasemaps();
        return available.isEmpty() ? null : available.get(0);
    }

    /**
     * Information about an installed basemap.
     */
    public static class BasemapInfo {
        /** Total size of all files in bytes. */
        private final long sizeBytes;
        /** Number of files in the basemap directory. */
        private final int fileCount;
        /** Last modified time of the basemap directory. */
        private final LocalDateTime lastModified;
        /** Absolute path to the basemap directory. */
        private final String path;

        /**
         * @param sizeBytes    total size of all files in bytes
         * @param fileCount    number of files in the basemap directory
         * @param lastModified last modified time of the basemap directory
         * @param path         absolute path to the basemap directory
         */
        BasemapInfo(long sizeBytes, int fileCount, LocalDateTime lastModified, String path) {
            this.sizeBytes = sizeBytes;
            this.fileCount = fileCount;
            this.lastModified = lastModified;
            this.path = path;
        }

        /** @return total size of all files in bytes */
        public long getSizeBytes() { return sizeBytes; }
        /** @return number of files in the basemap directory */
        public int getFileCount() { return fileCount; }
        /** @return last modified time of the basemap directory */
        public LocalDateTime getLastModified() { return lastModified; }
        /** @return absolute path to the basemap directory */
        public String getPath() { return path; }

        /** @return human-readable size string */
        public String getSizeHuman() {
            if (sizeBytes < 1024) return sizeBytes + " B";
            if (sizeBytes < 1024 * 1024) return String.format(Locale.US, "%.0f KB", sizeBytes / 1024.0);
            if (sizeBytes < 1024 * 1024 * 1024) return String.format(Locale.US, "%.1f MB", sizeBytes / (1024.0 * 1024.0));
            return String.format(Locale.US, "%.2f GB", sizeBytes / (1024.0 * 1024.0 * 1024.0));
        }

        @Override
        public String toString() {
            return "BasemapInfo{size=" + getSizeHuman() + ", files=" + fileCount + "}";
        }
    }

    /**
     * Get information about the installed basemap.
     *
     * @return basemap info, or null if not installed
     */
    public BasemapInfo getInstalledBasemapInfo() {
        Path basemapDir = getBasemapDirectory();
        if (!Files.isDirectory(basemapDir)) {
            return null;
        }
        try {
            long size;
            try (java.util.stream.Stream<Path> files = Files.walk(basemapDir)) {
                size = files
                    .filter(Files::isRegularFile)
                    .mapToLong(p -> {
                        try { return Files.size(p); }
                        catch (IOException e) { return 0; }
                    })
                    .sum();
            }

            int fileCount;
            try (java.util.stream.Stream<Path> files = Files.walk(basemapDir)) {
                fileCount = (int) files
                    .filter(Files::isRegularFile)
                    .count();
            }

            LocalDateTime modified = LocalDateTime.ofInstant(
                Files.getLastModifiedTime(basemapDir).toInstant(),
                ZoneId.systemDefault());

            return new BasemapInfo(size, fileCount, modified, basemapDir.toAbsolutePath().toString());
        } catch (IOException e) {
            return null;
        }
    }

    /**
     * Check if a basemap is installed locally.
     *
     * @return true if the basemap directory exists and contains map data
     */
    public boolean isBasemapInstalled() {
        Path basemapDir = getBasemapDirectory();
        if (!Files.isDirectory(basemapDir)) {
            return false;
        }
        // Check for at least one .osmscout file or water.idx
        try {
            try (java.util.stream.Stream<Path> entries = Files.list(basemapDir)) {
                return entries.anyMatch(p ->
                    p.toString().endsWith(".osmscout") ||
                    p.toString().endsWith(".idx") ||
                    Files.isDirectory(p));
            }
        } catch (IOException e) {
            return false;
        }
    }

    /**
     * Get the size of the installed basemap directory.
     *
     * @return size in bytes, or 0 if not installed
     */
    public long getInstalledBasemapSize() {
        Path basemapDir = getBasemapDirectory();
        if (!Files.isDirectory(basemapDir)) {
            return 0;
        }
        try {
            try (java.util.stream.Stream<Path> files = Files.walk(basemapDir)) {
                return files
                    .filter(Files::isRegularFile)
                    .mapToLong(p -> {
                        try { return Files.size(p); }
                        catch (IOException e) { return 0; }
                    })
                    .sum();
            }
        } catch (IOException e) {
            return 0;
        }
    }

    /**
     * Download a basemap archive and extract it to the basemap directory.
     * <p>
     * Downloads the tar.gz archive to a temporary file, extracts it to a
     * temporary directory, then atomically swaps the temp directory into
     * place (old directory kept as backup until the swap succeeds).
     *
     * @param archive  the basemap archive to download
     * @param listener callback for progress and completion events
     * @return a handle that can be used to cancel the download
     */
    public String downloadBasemap(BasemapArchive archive, MapDownloadListener listener) {
        String handle = java.util.UUID.randomUUID().toString();
        String mapName = "World Basemap";
        ActiveDownload ad = new ActiveDownload(handle, mapName, listener);
        activeDownloads.add(ad);

        Thread worker = new Thread(() -> {
            try {
                downloadAndExtract(ad, archive, listener);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                listener.onError(mapName, MapDownloadManager.DOWNLOAD_CANCELLED);
            } catch (Exception e) {
                if (ad.isCancelled()) {
                    // cancel() may abort a blocked read by closing the stream,
                    // surfacing as an IOException — report the cancel intent.
                    listener.onError(mapName, MapDownloadManager.DOWNLOAD_CANCELLED);
                } else {
                    listener.onError(mapName, e.getMessage());
                }
            } finally {
                activeDownloads.remove(ad);
            }
        }, "basemap-download");
        ad.setWorker(worker);
        worker.setDaemon(true);
        worker.start();

        return handle;
    }

    /**
     * Download tar.gz archive and extract to basemap directory.
     *
     * @param ad       active download record (cancellation + progress)
     * @param archive  the basemap archive to download
     * @param listener progress and completion callback
     * @throws Exception on any error during download or extraction
     */
    private void downloadAndExtract(ActiveDownload ad, BasemapArchive archive,
                                    MapDownloadListener listener) throws Exception {
        String mapName = ad.mapName;
        String url = getBasemapBaseUrl() + archive.getFileName();
        Path tempFile = Files.createTempFile("basemap-", ".tar.gz");
        Path tempDir = Files.createTempDirectory("basemap-extract-");
        Path finalDir = getBasemapDirectory();

        System.err.println("[BasemapManager] Starting download: " + url);
        System.err.println("[BasemapManager] Temp file: " + tempFile);
        System.err.println("[BasemapManager] Final dir: " + finalDir);

        try {
            // Download
            listener.onProgress(mapName, 0, archive.getSizeBytes());
            downloadToFile(ad, archive, url, tempFile, listener);

            // Extract
            System.err.println("[BasemapManager] Extracting to: " + tempDir);
            TarGz.extractTarGz(tempFile, tempDir);
            System.err.println("[BasemapManager] Extraction complete");

            installBasemap(tempDir, finalDir);

            listener.onComplete(mapName, finalDir.toAbsolutePath().toString());
            System.err.println("[BasemapManager] Basemap installed at: " + finalDir);

        } catch (Exception e) {
            System.err.println("[BasemapManager] Download failed: " + e.getMessage());
            // Clean up on failure
            deleteDirectory(tempDir);
            try { Files.deleteIfExists(tempFile); } catch (Exception ignored) {}
            throw e;
        } finally {
            try { Files.deleteIfExists(tempFile); } catch (Exception ignored) {}
        }
    }

    /**
     * Stream {@code url} into {@code tempFile}, reporting progress to {@code listener} and stopping at the first
     * chunk boundary the caller cancelled at.
     *
     * @param ad       active download record (cancellation + progress)
     * @param archive  the basemap archive being fetched
     * @param url      the archive's URL
     * @param tempFile the file the bytes are written to
     * @param listener progress and completion callback
     * @throws Exception on any error during the transfer, and on a cancellation
     */
    private void downloadToFile(ActiveDownload ad, BasemapArchive archive, String url, Path tempFile,
                                MapDownloadListener listener) throws Exception {
        String mapName = ad.mapName;
        HttpURLConnection conn = null;
        try {
            conn = (HttpURLConnection) URI.create(url).toURL().openConnection();
            conn.setRequestMethod("GET");
            conn.setConnectTimeout(15000);
            conn.setReadTimeout(30000);

            int status = conn.getResponseCode();
            if (status / 100 != 2) {
                String msg = "Server returned HTTP " + status + " for " + url;
                System.err.println("[BasemapManager] " + msg);
                throw new IOException(msg);
            }

            long downloaded = 0;
            byte[] buffer = new byte[8192];
            try (InputStream in = conn.getInputStream();
                 OutputStream out = Files.newOutputStream(tempFile)) {
                ad.setCurrentStream(in);
                int read;
                while ((read = in.read(buffer)) >= 0) {
                    throwIfCancelled(ad);
                    out.write(buffer, 0, read);
                    downloaded += read;
                    listener.onProgress(mapName, downloaded, archive.getSizeBytes());
                }
            } finally {
                ad.setCurrentStream(null);
            }

            // Cancel landed after the last chunk but before install: the download must not be installed.
            throwIfCancelled(ad);

            System.err.println("[BasemapManager] Download complete: " + downloaded + " bytes");
            listener.onProgress(mapName, archive.getSizeBytes(), archive.getSizeBytes());
        } finally {
            if (conn != null) {
                conn.disconnect();
            }
        }
    }

    /**
     * Abort the transfer when the caller cancelled it — the same report whether the cancel landed between chunks
     * or after the last one.
     *
     * @param ad active download record
     * @throws InterruptedException the cancellation, which also lets a blocked read be closed
     */
    private static void throwIfCancelled(ActiveDownload ad) throws InterruptedException {
        if (ad.isCancelled()) {
            System.err.println("[BasemapManager] " + MapDownloadManager.DOWNLOAD_CANCELLED);
            throw new InterruptedException(MapDownloadManager.DOWNLOAD_CANCELLED);
        }
    }

    /**
     * Flatten the extracted tree and swap it into {@code finalDir}, keeping the installed basemap as a backup until
     * the new one is in place.
     *
     * @param tempDir  the directory the archive was extracted into
     * @param finalDir the basemap directory the tree is installed as
     * @throws IOException when the swap fails; the previous basemap is restored first
     */
    private void installBasemap(Path tempDir, Path finalDir) throws IOException {
        // Flatten single-subdirectory archives (e.g., BaseMap-2026-02-23/)
        flattenSingleSubdir(tempDir);

        // Atomic swap: keep old basemap as backup until the new one is in place
        Path backupDir = null;
        if (Files.exists(finalDir)) {
            backupDir = finalDir.resolveSibling(BASEMAP_DIR_NAME + ".backup");
            deleteDirectory(backupDir);
            Files.move(finalDir, backupDir, StandardCopyOption.REPLACE_EXISTING);
        }
        try {
            moveIntoPlace(tempDir, finalDir);
        } catch (IOException e) {
            // Rollback: restore the previous basemap
            restoreBackup(backupDir, finalDir);
            throw e;
        }
        // Success: drop the backup
        if (backupDir != null) {
            deleteDirectory(backupDir);
        }
    }

    /**
     * Move the extracted tree onto {@code finalDir}, falling back to a recursive copy when the filesystem cannot
     * move it atomically.
     *
     * @param tempDir  the extracted tree
     * @param finalDir the basemap directory it is installed as
     * @throws IOException when neither the move nor the copy succeeds
     */
    private static void moveIntoPlace(Path tempDir, Path finalDir) throws IOException {
        Files.createDirectories(finalDir.getParent());
        try {
            Files.move(tempDir, finalDir, StandardCopyOption.ATOMIC_MOVE);
        } catch (java.nio.file.AtomicMoveNotSupportedException e) {
            // Fall back to recursive copy (cross-filesystem)
            System.err.println("[BasemapManager] Atomic move not supported, using recursive copy: " + e.getMessage());
            copyDirectory(tempDir, finalDir);
            deleteDirectory(tempDir);
        }
    }

    /**
     * Put the previous basemap back after a failed swap, when there was one.
     *
     * @param backupDir the directory the previous basemap was moved aside into, or {@code null}
     * @param finalDir  the basemap directory to restore it to
     * @throws IOException when the restore fails
     */
    private static void restoreBackup(Path backupDir, Path finalDir) throws IOException {
        if (backupDir != null && Files.exists(backupDir)) {
            deleteDirectory(finalDir);
            Files.move(backupDir, finalDir, StandardCopyOption.REPLACE_EXISTING);
        }
    }

    /**
     * Delete the installed basemap directory.
     *
     * @return true if deleted successfully, false if not installed or error
     */
    public boolean deleteBasemap() {
        Path basemapDir = getBasemapDirectory();
        if (!Files.exists(basemapDir)) {
            return false;
        }
        return deleteDirectory(basemapDir);
    }

    /**
     * Recursively delete a directory.
     *
     * @param dir directory to delete
     * @return true if deleted successfully, false on error
     */
    private static boolean deleteDirectory(Path dir) {
        try {
            try (java.util.stream.Stream<Path> paths = Files.walk(dir)) {
                paths.sorted(java.util.Comparator.reverseOrder())
                    .forEach(p -> {
                        try { Files.deleteIfExists(p); }
                        catch (IOException ignored) {}
                    });
            }
            return true;
        } catch (IOException e) {
            return false;
        }
    }

    /**
     * Recursively copy a directory tree.
     * Used as fallback when atomic move across filesystems is not supported.
     *
     * @param source source directory
     * @param target target directory (must not exist)
     * @throws IOException on I/O error
     */
    private static void copyDirectory(Path source, Path target) throws IOException {
        Files.createDirectories(target);
        try (java.util.stream.Stream<Path> stream = Files.walk(source)) {
            stream.forEach(sourcePath -> {
                try {
                    Path relative = source.relativize(sourcePath);
                    Path targetPath = target.resolve(relative);
                    if (Files.isDirectory(sourcePath)) {
                        Files.createDirectories(targetPath);
                    } else {
                        Files.copy(sourcePath, targetPath, StandardCopyOption.REPLACE_EXISTING);
                    }
                } catch (IOException e) {
                    throw new java.io.UncheckedIOException(e);
                }
            });
        }
    }

    /**
     * If the extracted directory contains exactly one subdirectory, move its
     * contents up one level. This handles archives that wrap content in a
     * top-level directory (e.g., {@code BaseMap-2026-02-23/}).
     *
     * @param dir extracted directory to flatten
     * @throws IOException on I/O error
     */
    private static void flattenSingleSubdir(Path dir) throws IOException {
        try (java.util.stream.Stream<Path> entries = Files.list(dir)) {
            List<Path> children = entries.collect(java.util.stream.Collectors.toList());
            if (children.size() == 1 && Files.isDirectory(children.get(0))) {
                Path subdir = children.get(0);
                System.err.println("[BasemapManager] Flattening single subdirectory: " + subdir.getFileName());
                try (java.util.stream.Stream<Path> subEntries = Files.list(subdir)) {
                    for (Path entry : (Iterable<Path>) subEntries::iterator) {
                        Path target = dir.resolve(entry.getFileName());
                        Files.move(entry, target, StandardCopyOption.REPLACE_EXISTING);
                    }
                }
                // Remove the now-empty subdirectory
                Files.delete(subdir);
            }
        }
    }

    /**
     * Cancel an active basemap download.
     *
     * @param handle the handle returned by {@link #downloadBasemap}
     */
    public void cancelDownload(String handle) {
        for (ActiveDownload ad : activeDownloads) {
            if (ad.handle.equals(handle)) {
                ad.cancel();
                return;
            }
        }
    }

    /**
     * Check if a basemap update is available.
     *
     * @return true if a newer basemap exists on the server
     */
    public boolean isUpdateAvailable() {
        if (!isBasemapInstalled()) {
            return false;
        }
        List<BasemapArchive> available = fetchAvailableBasemaps();
        if (available.isEmpty()) {
            return false;
        }
        // Simple heuristic: if the newest server archive is newer than
        // the installed basemap's modification time, an update is available.
        BasemapArchive latest = available.get(0);
        if (latest.getLastModified() == null) {
            return false;
        }
        Path basemapDir = getBasemapDirectory();
        try {
            long installedTime = Files.getLastModifiedTime(basemapDir).toMillis();
            long serverTime = latest.getLastModified()
                .atZone(ZoneId.systemDefault())
                .toInstant()
                .toEpochMilli();
            return serverTime > installedTime;
        } catch (IOException e) {
            return false;
        }
    }

    /** Tracks an active basemap download. */
    private static class ActiveDownload {
        final String handle;
        final String mapName;
        final MapDownloadListener listener;
        private Thread worker;
        private volatile InputStream currentStream;
        private volatile boolean cancelled;

        ActiveDownload(String handle, String mapName, MapDownloadListener listener) {
            this.handle = handle;
            this.mapName = mapName;
            this.listener = listener;
        }

        void setWorker(Thread worker) {
            this.worker = worker;
        }

        void setCurrentStream(InputStream stream) {
            this.currentStream = stream;
        }

        void cancel() {
            cancelled = true;
            if (worker != null) {
                worker.interrupt();
            }
            InputStream s = currentStream;
            if (s != null) {
                try {
                    s.close();
                } catch (Exception ignored) {
                }
            }
        }

        boolean isCancelled() {
            return cancelled;
        }
    }
}
