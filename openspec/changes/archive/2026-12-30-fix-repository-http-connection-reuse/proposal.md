# Proposal — fix repository HTTP connection reuse

LOOP-ROUTE: guidelines/DesignStack.md §9

## Why

`HttpUrlFetcher` calls `connection.disconnect()` in `finally` after both successful text reads and
successful file downloads (`app/src/main/java/com/naviveylin/data/HttpUrlFetcher.kt:80,97` before this
change). A fully consumed `HttpURLConnection` is therefore torn down instead of remaining eligible for
the platform keep-alive pool, so repository index, metadata, and file requests pay repeated connection
setup. The same transport allocates only 8 KiB per download read (`:208` before this change).

Root cause in one sentence: successful repository requests disconnect their exhausted transport and
read bodies through an undersized 8 KiB buffer.

Evidence — red tests against the old behavior:

- `HttpUrlFetcherTest#aCompletedTextRequestDoesNotDisconnectItsConnection` and
  `HttpUrlFetcherTest#aCompletedDownloadDoesNotDisconnectItsConnection` fail because successful reads
  call `disconnect()`.
- `HttpUrlFetcherTest#theDownloadReadsWithA64KbBuffer` fails with `expected:<65536> but was:<8192>`.
- Focused run: XML `tests="12" failures="3" errors="0" timestamp="2026-12-30T12:53:39.897Z"`.

## What Changes

- Keep a successful repository connection eligible for reuse: close its fully-read response stream,
  but call `disconnect()` only when the request fails or is cancelled.
- Raise the download read buffer from 8 KiB to 64 KiB.
- Add one internal connection-opener seam so host tests observe the connection lifecycle directly.

No breaking API change. Transport remains `HttpURLConnection`; no new dependency.

## Capabilities

### New Capabilities

none

### Modified Capabilities

- `map-download-infrastructure`: require completed repository HTTP reads to remain reusable and
  require 64 KiB download reads.

## Impact

- Affected module: `app`.
- Affected production file: `app/src/main/java/com/naviveylin/data/HttpUrlFetcher.kt`.
- Affected test file: `app/src/test/java/com/naviveylin/data/HttpUrlFetcherTest.kt`.
- Scope: phone and automotive app variants; both use this repository transport.
- Rollback: restore unconditional `disconnect()` in the two request paths and the 8 KiB buffer.
- `osmscout-client-java` disconnect sites remain out of scope.

**Surface, counted before the plan was fixed:** `surface: 10 matches in 2 files — tools/look.sh
'disconnect\(\)|BUFFER_BYTES' --path app/src` (5 test assertions and 5 production sites).
