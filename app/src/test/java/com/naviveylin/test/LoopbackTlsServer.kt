package com.naviveylin.test

import com.sun.net.httpserver.HttpsConfigurator
import com.sun.net.httpserver.HttpsServer
import java.net.InetSocketAddress
import java.security.KeyStore
import javax.net.ssl.HttpsURLConnection
import javax.net.ssl.KeyManagerFactory
import javax.net.ssl.SSLContext
import javax.net.ssl.TrustManagerFactory

/**
 * The host tests' stand-in for a map repository's server: the same `com.sun.net.httpserver` server
 * the fixtures already used, served over TLS.
 *
 * `RepositoryUrlPlanner.sourceRefusal` refuses every non-`https` base URL before a request is made
 * (spec `basemap-download` — "A repository is fetched over an authenticated transport"), so a
 * fixture that served the repository over plain HTTP would assert the behaviour this change
 * removed. The certificate is this build's own: `src/test/resources/test-tls.p12`, self-signed,
 * `CN=localhost` with the subject alternative name `ip:127.0.0.1,dns:localhost`, store password
 * `testtls`. It names the loopback address the fixtures bind to, so the default hostname verifier
 * still checks the name it is given.
 */
object LoopbackTlsServer {

    private const val KEYSTORE_RESOURCE = "test-tls.p12"
    private const val KEYSTORE_PASSWORD = "testtls"

    private fun sslContext(): SSLContext {
        val keyStore = KeyStore.getInstance("PKCS12")
        val stream = requireNotNull(javaClass.classLoader?.getResourceAsStream(KEYSTORE_RESOURCE)) {
            "$KEYSTORE_RESOURCE is missing from the unit-test resources"
        }
        stream.use { keyStore.load(it, KEYSTORE_PASSWORD.toCharArray()) }
        val keyManagers = KeyManagerFactory.getInstance(KeyManagerFactory.getDefaultAlgorithm())
            .apply { init(keyStore, KEYSTORE_PASSWORD.toCharArray()) }
        val trustManagers = TrustManagerFactory.getInstance(TrustManagerFactory.getDefaultAlgorithm())
            .apply { init(keyStore) }
        return SSLContext.getInstance("TLS").apply {
            init(keyManagers.keyManagers, trustManagers.trustManagers, null)
        }
    }

    /**
     * Let the JVM's default `https` connections trust the fixture certificate.
     *
     * The app's fetcher opens `url.openConnection()` and installs no factory of its own, so this is
     * the one seam a host test has; it narrows the default to this certificate rather than widening
     * it, and it is only called from the fixtures that start [start].
     */
    fun trustFixtureCertificate() {
        HttpsURLConnection.setDefaultSSLSocketFactory(sslContext().socketFactory)
    }

    /** A TLS server on a free loopback port; the caller adds its contexts and starts it. */
    fun start(): HttpsServer =
        HttpsServer.create(InetSocketAddress("127.0.0.1", 0), 0).apply {
            httpsConfigurator = HttpsConfigurator(sslContext())
        }
}
