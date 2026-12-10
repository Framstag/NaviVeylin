package com.framstag.libosmscout.client;

import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URI;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.Collections;
import java.util.List;
import java.util.concurrent.CopyOnWriteArrayList;

/**
 * Manager for downloading maps from configured map providers.
 * <p>
 * Wraps native C++ {@code MapDownloadService} methods via JNI.
 * Thread-safe for concurrent access.
 * <p>
 * Uses {@link HttpURLConnection} instead of {@code java.net.http.HttpClient}
 * for Android compatibility (no desugaring dependency).
 */
public class MapDownloadManager {

    /**
     * The database format version this client can read — the same value the native layer uses as
     * {@code FILE_FORMAT_VERSION}, and the version slot a repository database is addressed with.
     * One value for both, so a provider listing's version bounds and a repository's slot URL
     * cannot drift apart (spec: map-download-infrastructure — "Database format version has one
     * source of truth").
     */
    public static final int DATABASE_FORMAT_VERSION = 27;

    /**
     * The message a cancelled download reports to its listener.
     * <p>
     * One constant for the three places a worker reports a cancellation — the cancel branch of the map loop,
     * the cancel branch of a single file's transfer, and the interrupt that stops the transfer itself. A caller
     * matches on this text, so it is spelled once (java:S1192, issue #1199).
     */
    static final String DOWNLOAD_CANCELLED = "Download cancelled";

    /** Reference to the OSMScoutClient that owns this manager. */
    private final OSMScoutClient client;
    /** List of currently active downloads. */
    private final List<ActiveDownload> activeDownloads = new CopyOnWriteArrayList<>();

    /**
     * Package-private constructor, called from OSMScoutClient.
     *
     * @param client the owning OSMScoutClient
     */
    MapDownloadManager(OSMScoutClient client) {
        this.client = client;
    }

    /**
     * Fetch the list of available maps from a provider.
     *
     * @param provider the map provider to query
     * @return list of top-level entries (directories may have children)
     */
    public List<AvailableMapEntry> fetchAvailableMaps(MapProvider provider) {
        try {
            String urlStr = listingUrl(provider);

            HttpURLConnection conn = (HttpURLConnection) URI.create(urlStr).toURL().openConnection();
            conn.setRequestMethod("GET");
            conn.setConnectTimeout(15000);
            conn.setReadTimeout(15000);

            int status = conn.getResponseCode();
            if (status / 100 != 2) {
                System.err.println("[MapDownloadManager] HTTP error: " + status);
                return Collections.emptyList();
            }

            String json = new String(conn.getInputStream().readAllBytes());
            conn.disconnect();
            return nativeParseMapList(json, provider);
        } catch (Exception e) {
            System.err.println("[MapDownloadManager] HTTP error: " + e.getMessage());
            return Collections.emptyList();
        }
    }

    /**
     * Build the provider listing URL for {@code provider}, substituting the version bounds and the
     * locale.
     * <p>
     * Extracted from {@link #fetchAvailableMaps} so the version bounds are testable without HTTP
     * and without the native parse step: both bounds come from {@link #DATABASE_FORMAT_VERSION}.
     *
     * @param provider the provider whose list URI template to fill in
     * @return the listing URL with {@code %1}/{@code %2} replaced by the database format version
     *         and {@code %3} by the requested locale
     */
    static String listingUrl(MapProvider provider) {
        return provider.getListUri()
            .replace("%1", String.valueOf(DATABASE_FORMAT_VERSION))
            .replace("%2", String.valueOf(DATABASE_FORMAT_VERSION))
            .replace("%3", "en");
    }

    /**
     * Download a map to the specified directory.
     *
     * The download runs on its own worker thread. Anything that thread terminates with — an
     * {@link Exception} or an {@link Error}, such as the {@link UnsatisfiedLinkError} a missing native
     * symbol throws — is reported through {@code listener}, so a worker that dies is a download error the
     * caller (and a test's listener) sees instead of an uncaught throwable on a thread nobody awaits.
     *
     * @param entry    the map entry to download
     * @param targetDir local directory to download into
     * @param listener callback for progress and completion events
     * @return a handle that can be used to cancel the download
     */
    public synchronized String downloadMap(AvailableMapEntry entry,
                                            Path targetDir,
                                            MapDownloadListener listener) {
        String handle = java.util.UUID.randomUUID().toString();
        ActiveDownload ad = new ActiveDownload(handle, entry.getName(), listener);
        activeDownloads.add(ad);

        Thread worker = new Thread(() -> {
            try {
                downloadMapInJava(ad, entry, targetDir, listener);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                listener.onError(entry.getName(), DOWNLOAD_CANCELLED);
            } catch (Throwable e) {
                // Catch Throwable, not Exception: this is the worker's top-level boundary, and the failures
                // it must report are Errors too — a real map download's first fallible step is a native
                // call, and a linker or class-initialisation failure is an Error (guidelines/Design.md §4).
                listener.onError(entry.getName(), failureMessage(e));
            } finally {
                activeDownloads.remove(ad);
            }
        }, "map-download-" + entry.getName());
        ad.setWorker(worker);
        worker.setDaemon(true);
        worker.start();

        return handle;
    }

    /**
     * The message a failed download reports. An {@link Exception} keeps the message it carried before the
     * worker caught {@code Throwable} — word for word, because that text reaches the user. An {@link Error}
     * is never a download outcome, so it is reported as its class plus message rather than as a bare string:
     * {@code UnsatisfiedLinkError}'s own message is only the native signature, which names no failure.
     */
    private static String failureMessage(Throwable failure) {
        if (failure instanceof Exception) {
            String message = failure.getMessage();
            return message != null ? message : failure.toString();
        }
        return failure.toString();
    }

    /**
     * Synchronous map download orchestration done entirely in Java.
     * Called on the background worker thread.
     */
    private void downloadMapInJava(ActiveDownload ad,
                                    AvailableMapEntry entry,
                                    Path targetDir,
                                    MapDownloadListener listener) throws Exception {
        String mapName = entry.getName();
        if (entry.isDirectory()) {
            throw new IllegalArgumentException("Cannot download a directory entry: " + mapName);
        }

        listener.onProgress(mapName, 0, entry.getSize());

        if (!nativePrepareMapDirectory(entry, targetDir.toString())) {
            throw new RuntimeException("Failed to prepare map directory");
        }

        String[] fileNames = nativeGetMapFileNames();
        String serverBase = entry.getProvider().getUri() + "/" + entry.getServerDirectory();
        long totalBytes = entry.getSize();
        long downloadedBytes = 0;

        for (String fileName : fileNames) {
            if (ad.isCancelled()) {
                cleanupDirectory(targetDir);
                listener.onError(mapName, DOWNLOAD_CANCELLED);
                return;
            }

            String fileUrl = serverBase + "/" + fileName;
            Path tempFile = targetDir.resolve(fileName + ".download");
            Path finalFile = targetDir.resolve(fileName);

            boolean ok = downloadSingleFile(ad, fileUrl, tempFile, mapName, listener,
                                            downloadedBytes, totalBytes);
            if (!ok) {
                cleanupDirectory(targetDir);
                listener.onError(mapName, ad.isCancelled() ? DOWNLOAD_CANCELLED : "Failed to download " + fileName);
                return;
            }

            Files.move(tempFile, finalFile, StandardCopyOption.REPLACE_EXISTING);

            long size = 0;
            try {
                size = Files.size(finalFile);
            } catch (Exception ignored) {
            }
            downloadedBytes += size;
        }

        if (!nativeRegisterMapDirectory(targetDir.toString())) {
            cleanupDirectory(targetDir);
            listener.onError(mapName, "Failed to register map directory");
            return;
        }

        listener.onComplete(mapName, targetDir.toString());
    }

    /**
     * Download a single file using {@link HttpURLConnection}.
     */
    private boolean downloadSingleFile(ActiveDownload ad,
                                        String url,
                                        Path dest,
                                        String mapName,
                                        MapDownloadListener listener,
                                        long currentBase,
                                        long totalBytes) {
        HttpURLConnection conn = null;
        try {
            conn = (HttpURLConnection) URI.create(url).toURL().openConnection();
            conn.setRequestMethod("GET");
            conn.setConnectTimeout(15000);
            conn.setReadTimeout(30000);

            int status = conn.getResponseCode();
            if (status / 100 != 2) {
                return false;
            }

            Files.createDirectories(dest.getParent());

            long fileSize = 0;
            byte[] buffer = new byte[8192];
            try (InputStream in = conn.getInputStream();
                 OutputStream out = Files.newOutputStream(dest)) {
                ad.setCurrentStream(in);
                int read;
                while ((read = in.read(buffer)) >= 0) {
                    if (ad.isCancelled()) {
                        throw new InterruptedException(DOWNLOAD_CANCELLED);
                    }
                    out.write(buffer, 0, read);
                    fileSize += read;
                    listener.onProgress(mapName, currentBase + fileSize, totalBytes);
                }
            } finally {
                ad.setCurrentStream(null);
            }

            listener.onProgress(mapName, currentBase + fileSize, totalBytes);
            return true;
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            return false;
        } catch (Exception e) {
            if (!ad.isCancelled()) {
                System.err.println("[MapDownloadManager] download failed for " + url + ": " + e.getMessage());
            }
            return false;
        } finally {
            if (conn != null) {
                conn.disconnect();
            }
        }
    }

    /**
     * Remove a partially downloaded directory.
     */
    private void cleanupDirectory(Path dir) {
        try (java.util.stream.Stream<Path> paths = Files.walk(dir)) {
            paths.sorted(java.util.Comparator.reverseOrder())
                .forEach(p -> {
                    try {
                        Files.deleteIfExists(p);
                    } catch (Exception ignored) {
                    }
                });
        } catch (Exception e) {
            System.err.println("[MapDownloadManager] cleanup failed: " + e.getMessage());
        }
    }

    /**
     * Cancel an active download by handle.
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
     * Register a downloaded map directory with the native map manager, so a map that just finished
     * downloading appears in the installed list without an app restart.
     * <p>
     * Exposes the native registration the provider download path already uses internally. It is
     * deliberately not final: the repository download path in the app is tested with a subclass
     * that records the call instead of executing native code (the host test stub exports no JNI
     * symbols).
     *
     * @param path absolute path of the directory to register
     * @return true when the map manager accepted the directory
     */
    public boolean registerMapDirectory(String path) {
        return nativeRegisterMapDirectory(path);
    }

    /**
     * Get the list of installed map directories.
     *
     * @return list of directory paths
     */
    public List<String> getInstalledMaps() {
        return nativeGetInstalledMaps();
    }

    /**
     * Delete an installed map by directory path.
     *
     * @param path the directory path of the map to delete
     * @return true if deleted successfully
     */
    public boolean deleteMap(String path) {
        return nativeDeleteMap(path);
    }

    // ---- Native methods ----

    private native List<AvailableMapEntry> nativeParseMapList(String json, MapProvider provider);
    private native String[] nativeGetMapFileNames();
    private native boolean nativePrepareMapDirectory(AvailableMapEntry entry, String targetDir);
    private native boolean nativeRegisterMapDirectory(String targetDir);
    private native void nativeCancelDownload(String handle);
    private native List<String> nativeGetInstalledMaps();
    private native boolean nativeDeleteMap(String path);

    // ---- Internal helper ----

    /** Tracks an active download. */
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
