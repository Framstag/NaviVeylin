# Design — fix repository HTTP connection reuse

LOOP-ROUTE: guidelines/DesignStack.md §9

## Root cause

Both request paths in `HttpUrlFetcher` own an `HttpURLConnection` and call `disconnect()` in a
`finally` block. On success that happens after the body is exhausted, when the transport could
already return the connection to the platform keep-alive pool. The download path also allocates an
8 KiB read buffer.

## D1 — Success and failure have different teardown

A successful response is fully read and its input stream is closed. The connection is left intact
so the platform can pool it. Any failed or cancelled request calls `disconnect()`, preserving the
existing cleanup guarantee.

| outcome | response stream | connection |
|---|---|---|
| completed text read | closed | not disconnected |
| completed download | closed | not disconnected |
| HTTP status failure | not required | disconnected |
| transport failure or cancellation | not required | disconnected |

The text path uses a `completed` flag because its status and body read share one `try`/`catch`.
The download path uses `streamBody`'s failure result; cancellation rethrows and is disconnected by
an explicit catch.

## D2 — The transport stays `HttpURLConnection`

The existing project rule (`guidelines/DesignStack.md` §9) requires Android-compatible HTTP.
OkHttp and `java.net.http` were rejected when the repository transport was chosen. This change
changes connection lifetime, not transport family.

## D3 — Buffer size

`BUFFER_BYTES` becomes `64 * 1024`. The test reads the constant from the production class so the
case can compile and fail against the old 8 KiB value.

## Test seam

`HttpUrlFetcher.connectionOpener` is an internal function seam around `URL.openConnection()`. It
lets host tests supply a mock `HttpURLConnection` and directly observe `disconnect()`, while the
production default remains unchanged.

## Risks and bounds

- A successful connection may remain pooled by Android rather than being closed immediately. This
  is intended: the platform owns pool lifetime and reclaims idle connections.
- Failed requests still disconnect, so error paths cannot leak a connection.
- `osmscout-client-java` has separate transport code and remains out of scope.

## Open decisions

none
