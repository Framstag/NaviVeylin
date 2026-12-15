# Design — the download keeps four file transfers open

## Root cause

`DatabaseDownloader.download` starts one transfer, awaits it to completion, verifies it, moves it into place, and
only then starts the next (`DatabaseDownloader.kt:42-85`). The loop's shape, not the transport, is the bound: one
stream is open at any moment, so a full region costs the sum of its files divided by one stream's throughput.

## The single fix

Split the plan into its data files and its type configuration; fetch the data files in batches of
`MAX_CONCURRENT_FILES` (= 4) with `coroutineScope { batch.map { async { downloadFile(…) } }.awaitAll() }`; fetch the
type configuration serially afterwards; keep the metadata write and every delete-on-failure exactly where they are.

Why four: the repository's aggregate throughput plateaus at ~1.5-1.7 MB/s, four streams already reach 1.73 MB/s and
twelve measure 1.55 MB/s, so a larger bound buys nothing and costs sockets. The bound is a constant, not derived from
the plan, because the plateau is a property of the server, not of the plan's file count.

Progress is one `AtomicLong` of bytes written, incremented per chunk and reported under a lock: summing per-file
counters under concurrency would let a completed file's bytes and an in-flight file's bytes be counted twice or not
at all, and would let the number go backwards.

Cancellation stays cooperative per chunk (`RepositoryTransferCancelled`), so with several files in flight each one
aborts itself at its next chunk and the directory is deleted once, by the caller of the batch.

## Invariants this change must not break

- **The type configuration is installed last** (`map-repository-source`). It is fetched only after every data file
  has been moved into place, so its `.download` file and its move are still the last writes in the directory.
- **Nothing partial survives**: any failed or cancelled file ends the download, which deletes the target directory —
  a file another worker completed before the failure is deleted with it.
- **Each file is requested once**, from the metadata's own version slot.

## Blast radius

Three files in `:core` (one engine, one fixture, one test class) plus the delta spec. `SlotInstall.downloadInto` and
`RepositoryDatabaseInstaller` call `download` unchanged. `RepositoryBasemapTest`, `MapUpdateCheckTest`,
`RepositorySourceListerTest` and `BasemapUpdateComparisonTest` share `FakeRepositoryFetcher` and are unaffected: the
fixture's new `yield()` only interleaves, and their `requested` assertions are on text/metadata fetches that still
happen before the download loop.

## Alternatives the evidence eliminated

- **A larger read buffer** (`HttpUrlFetcher.BUFFER_BYTES`, 8 KiB): eliminated by the item's own measurement — a
  client with a larger buffer measured the same 0.41-0.66 MB/s single-stream through the same proxy, and 5.95 MB/s
  against the origin, so the loss is concurrency, not buffer size.
- **Twelve streams**: eliminated by the measurement — 1.55 MB/s against four streams' 1.73 MB/s.
- **A bound derived from the plan** (e.g. one stream per file): eliminated by the same plateau, which is a server
  aggregate, so a bigger plan would open more sockets for no gain.
- **Fixing the proxy's ~13 Mb/s aggregate ceiling**: out of scope by the item — concurrency recovers 2.6-4x on the
  path as it is.

## Rollback

Revert the three files. The downloader returns to the serial loop, `FakeRepositoryFetcher` loses `maxConcurrent`, and
the two restated assertions return to their list-equality form.
