package com.naviveylin.core.mapsource.port
/**
 * Why a repository request or document could not be used.
 *
 * The protocol layer reports *what* went wrong and carries no wording: the surface that shows the
 * outcome turns a case into a translatable message (`:core` owns no wording — spec `i18n-l10n`,
 * `guidelines/UI.md` §10).
 */
sealed interface RepositoryFailure {

    /** The document is not valid JSON. */
    data object MalformedDocument : RepositoryFailure

    /** The document is JSON but not the kind of document that was requested. */
    data object WrongDocumentKind : RepositoryFailure

    /** The document carries a schema version this client does not support. */
    data class UnsupportedSchema(val found: Int?) : RepositoryFailure

    /** The server answered with a status that is not a success. */
    data class HttpStatus(val status: Int) : RepositoryFailure

    /** The request failed before a response arrived. */
    data class TransportFailed(val cause: String?) : RepositoryFailure

    /**
     * The source is served over plain HTTP, which this build refuses, so the request was never sent.
     *
     * The shipped build permits no cleartext transport (spec `basemap-download` — "A repository is
     * fetched over an authenticated transport", change `the-repository-transport-is-https-only`), and
     * the source refuses such a URL before any request rather than letting the platform report a
     * generic transport failure (issue #1330).
     */
    data object CleartextBlocked : RepositoryFailure

    /**
     * The base URL is not one an HTTP request can use: it could not be parsed, or its scheme is not
     * HTTP.
     *
     * Distinct from [TransportFailed] on purpose: nothing was sent, and the fix is in the URL the
     * user typed, not in the network (spec `map-download-infrastructure` — "A base URL that cannot
     * be parsed is reported as an unusable URL", "A base URL with a non-HTTP scheme is reported as
     * an unusable URL").
     */
    data object MalformedUrl : RepositoryFailure

    /** The requested database is not published for this client's database format version. */
    data object DatabaseNotPublished : RepositoryFailure

    /** A downloaded file did not match the size or checksum its metadata states. */
    data class VerificationFailed(val fileName: String) : RepositoryFailure

    /** The database's metadata names a different database format version than this client reads. */
    data class DatabaseVersionMismatch(val found: Int?) : RepositoryFailure

    /** The database's metadata names no data files, so the database cannot be installed. */
    data object NoFilesPublished : RepositoryFailure

    /**
     * A fully transferred and verified database could not be placed over the installation it replaces.
     *
     * The installation that was there is unchanged or restored, so this reports a failed update, not lost
     * data (spec `map-updates` — "An update replaces the installation only when it is complete").
     */
    data object InstallFailed : RepositoryFailure
}
