# Spec Delta — map-download-infrastructure

## MODIFIED Requirements

### Requirement: HttpURLConnection for HTTP

The system SHALL use `java.net.HttpURLConnection` instead of `java.net.http.HttpClient` for all map download HTTP requests, including basemap probe and download requests.

#### Scenario: HTTP works on all Android versions
- **WHEN** `MapDownloadManager.fetchAvailableMaps()` or `downloadMap()` is called
- **THEN** HTTP requests use `HttpURLConnection`
- **AND** no desugaring or additional dependencies are required

#### Scenario: Basemap requests use HttpURLConnection
- **WHEN** the system probes `{provider.uri}/basemap/` or downloads a basemap archive
- **THEN** the HTTP requests use `HttpURLConnection`
- **AND** the basemap flow works without `java.net.http` availability

#### Scenario: Repository requests use HttpURLConnection
- **WHEN** the system fetches a repository's region index, a database's metadata, a database file, or its basemap manifest or slot files
- **THEN** every one of those requests uses `HttpURLConnection`
- **AND** no repository code path imports `java.net.http`

#### Scenario: Completed repository requests remain reusable

- **WHEN** a repository text request or file download completes after fully reading its response body
- **THEN** the response stream is closed
- **AND** the connection is not disconnected, so the platform may reuse it from its keep-alive pool
- **Case**: `HttpUrlFetcherTest#aCompletedTextRequestDoesNotDisconnectItsConnection`, `HttpUrlFetcherTest#aCompletedDownloadDoesNotDisconnectItsConnection`

#### Scenario: Failed repository requests disconnect

- **WHEN** a repository request fails with a transport or HTTP status error
- **THEN** its connection is disconnected
- **Case**: `HttpUrlFetcherTest#aFailedRequestDisconnectsItsConnection`

#### Scenario: Repository downloads read with a 64 KiB buffer

- **WHEN** the system reads a repository file response
- **THEN** each read uses a 64 KiB buffer
- **Case**: `HttpUrlFetcherTest#theDownloadReadsWithA64KbBuffer`
