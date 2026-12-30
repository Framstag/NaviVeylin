package com.naviveylin.data

import android.security.NetworkSecurityPolicy
import com.naviveylin.core.diagnostics.DiagnosticsLog
import com.naviveylin.core.mapsource.port.RepositoryFailure
import com.naviveylin.core.mapsource.port.RepositoryFetcher
import com.naviveylin.core.mapsource.port.RepositoryTransferCancelled
import com.naviveylin.core.mapsource.port.TextFetch
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.net.HttpURLConnection
import java.net.URI
import java.net.URL
import javax.inject.Inject
import javax.inject.Singleton

/**
 * The app's implementation of the repository protocol's network seam, over [HttpURLConnection].
 *
 * [HttpURLConnection] rather than `java.net.http.HttpClient`, so the repository path needs no
 * desugaring on any supported Android version (spec `map-download-infrastructure` — "HttpURLConnection
 * for HTTP").
 *
 * Every request runs on [ioDispatcher], so a caller never blocks the main thread on it
 * (`guidelines/Design.md` §4). A failed request is logged with its URL and reason, never with a
 * coordinate (`guidelines/Logging.md` §2).
 *
 * Two failures are told apart from a transport error on purpose, because both are decided before a
 * byte is sent and both point at the request rather than at the network: a plain-HTTP request the
 * platform's cleartext policy refuses ([RepositoryFailure.CleartextBlocked]) and a base URL that is
 * not an HTTP URL ([RepositoryFailure.MalformedUrl]) — one that cannot be parsed, or one whose scheme
 * is neither `http` nor `https`.
 */
@Singleton
class HttpUrlFetcher @Inject constructor() : RepositoryFetcher {

    /**
     * Dispatcher the blocking request runs on. A test may replace it; the default is the IO dispatcher
     * (the seam pattern `SettingsStorage` and `ViewportStorage` use in this module).
     */
    internal var ioDispatcher: CoroutineDispatcher = Dispatchers.IO

    /**
     * Opens the transport for a parsed repository URL. A test may replace it to observe the
     * connection lifecycle without replacing the transport implementation.
     */
    internal var connectionOpener: (URL) -> HttpURLConnection = { url ->
        url.openConnection() as HttpURLConnection
    }

    /**
     * Whether the platform permits a plain-HTTP request to [host]. A test may replace it; the default
     * reads `NetworkSecurityPolicy`, which exists only on Android.
     *
     * Consulted for `http` URLs only: an `https` URL's transport is decided by TLS validation, which
     * this policy neither grants nor withholds.
     */
    internal var cleartextPermitted: (String) -> Boolean = { host ->
        NetworkSecurityPolicy.getInstance().isCleartextTrafficPermitted(host)
    }

    /** Exposes the platform policy to the map manager's source-selection check. */
    override fun isCleartextPermitted(host: String): Boolean = cleartextPermitted(host)

    override suspend fun text(url: String): TextFetch = withContext(ioDispatcher) {
        policyRefusal(url)?.let { return@withContext TextFetch.Failed(it) }
        val connection = try {
            openConnection(url)
        } catch (unusable: UnusableUrl) {
            return@withContext TextFetch.Failed(unusableUrlFailure(url, unusable))
        } catch (error: Exception) {
            return@withContext TextFetch.Failed(failureFor(url, error))
        }
        var completed = false
        try {
            val status = connection.responseCode
            if (status / 100 != 2) {
                report(url, "HTTP $status")
                TextFetch.Failed(RepositoryFailure.HttpStatus(status))
            } else {
                val input = connection.inputStream
                val body = input.readBytes()
                input.close()
                completed = true
                TextFetch.Loaded(body.toString(Charsets.UTF_8))
            }
        } catch (error: Exception) {
            TextFetch.Failed(failureFor(url, error))
        } finally {
            if (!completed) connection.disconnect()
        }
    }

    override suspend fun download(url: String, onBytes: (ByteArray, Int) -> Unit): RepositoryFailure? =
        withContext(ioDispatcher) {
            policyRefusal(url)?.let { return@withContext it }
            val connection = try {
                openConnection(url)
            } catch (unusable: UnusableUrl) {
                return@withContext unusableUrlFailure(url, unusable)
            } catch (error: Exception) {
                return@withContext failureFor(url, error)
            }
            try {
                val failure = streamBody(connection, url, onBytes)
                if (failure != null) connection.disconnect()
                failure
            } catch (cancelled: RepositoryTransferCancelled) {
                connection.disconnect()
                throw cancelled
            }
        }

    /**
     * Read the response into [onBytes] and answer the failure the transfer ended at, or null when it completed.
     *
     * @param connection the open GET connection
     * @param url the URL, for the failure report
     * @param onBytes receives each chunk and its length
     */
    private fun streamBody(
        connection: HttpURLConnection,
        url: String,
        onBytes: (ByteArray, Int) -> Unit
    ): RepositoryFailure? {
        try {
            val status = connection.responseCode
            if (status / 100 != 2) {
                report(url, "HTTP $status")
                return RepositoryFailure.HttpStatus(status)
            }
            val input = connection.inputStream
            var completed = false
            try {
                val buffer = ByteArray(BUFFER_BYTES)
                while (true) {
                    val read = input.read(buffer)
                    if (read < 0) {
                        break
                    }
                    // Throws RepositoryTransferCancelled when the caller cancels: it must pass
                    // through as a cancellation, not as a transfer failure.
                    onBytes(buffer, read)
                }
                completed = true
                return null
            } finally {
                if (completed) input.close()
            }
        } catch (cancelled: RepositoryTransferCancelled) {
            throw cancelled
        } catch (error: Exception) {
            return failureFor(url, error)
        }
    }

    /**
     * Open a GET connection with the timeouts the download path uses.
     *
     * A URL whose scheme is neither `http` nor `https` is rejected as unusable here: no such URL can
     * become an [HttpURLConnection], so the cast below would otherwise throw `ClassCastException` and
     * reach the caller as a transport failure.
     */
    private fun openConnection(url: String): HttpURLConnection {
        val parsed = try {
            URI.create(url).toURL()
        } catch (error: Exception) {
            throw UnusableUrl(error)
        }
        if (!isHttpScheme(parsed.protocol)) {
            throw UnusableUrl(IllegalArgumentException("unsupported scheme ${parsed.protocol}"))
        }
        val connection = connectionOpener(parsed)
        connection.requestMethod = "GET"
        connection.connectTimeout = CONNECT_TIMEOUT_MS
        connection.readTimeout = READ_TIMEOUT_MS
        return connection
    }

    /** Whether [protocol] is one of the two schemes an HTTP request can carry. */
    private fun isHttpScheme(protocol: String): Boolean =
        protocol.equals("http", ignoreCase = true) || protocol.equals("https", ignoreCase = true)

    /**
     * A plain-HTTP request the platform's cleartext policy refuses, or null when it permits it or the
     * request is not plain HTTP.
     *
     * Asked before connecting, so a refusal is reported as the policy decision it is rather than as
     * whatever exception the platform throws, and no request leaves the device.
     */
    private fun policyRefusal(url: String): RepositoryFailure? {
        val parsed = try {
            URI.create(url)
        } catch (error: Exception) {
            return null // an unparseable URL is reported as such by openConnection
        }
        if (!parsed.scheme.equals("http", ignoreCase = true)) return null
        val host = parsed.host ?: return null
        return if (cleartextPermitted(host)) null else RepositoryFailure.CleartextBlocked
    }

    /** Log and classify a URL the parse step rejected. */
    private fun unusableUrlFailure(url: String, unusable: UnusableUrl): RepositoryFailure {
        report(url, unusable.cause?.message ?: "unusable URL")
        return RepositoryFailure.MalformedUrl
    }

    /** Log and classify a thrown transport error. */
    private fun failureFor(url: String, error: Exception): RepositoryFailure {
        report(url, error.message ?: error.javaClass.simpleName)
        return RepositoryFailure.TransportFailed(error.message)
    }

    /** The parse step's failure: the URL's fault, never the transport's. */
    private class UnusableUrl(cause: Exception) : Exception(cause)

    /** Log a failed request with the URL and the reason — never a coordinate (`Logging.md` §2). */
    private fun report(url: String, reason: String) {
        DiagnosticsLog.log(TAG, "repository request failed url=$url reason=$reason")
    }

    private companion object {
        private const val TAG = "HttpUrlFetcher"
        private const val CONNECT_TIMEOUT_MS = 15_000
        private const val READ_TIMEOUT_MS = 30_000
        private const val BUFFER_BYTES = 64 * 1024
    }
}
