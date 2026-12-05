# Design — six directory streams closed by the code that opens them

## The root cause

`Files.list` and `Files.walk` each return a stream that owns a directory descriptor, and six sites in the two files
the sensor names consumed such a stream with a terminal operation and no `close`. In the base `b1ed5f0`:
`BasemapManager.java:471`, `:479` (the two walks of `getInstalledBasemapInfo`), `:505` (the listing behind
`isBasemapInstalled`), `:525` (`getInstalledBasemapSize`) and `:863` (`deleteDirectory`), plus
`MapDownloadManager.java:278` (`cleanupDirectory`).

The mechanism that makes this a defect rather than a style note is the early-stopping terminal operation: the listing
behind `isBasemapInstalled` (`anyMatch`) stops at the first `.osmscout`, `.idx` or directory it sees, and the walk
that was abandoned mid-traversal never closes the directory stream it holds — the descriptor survives the query and
waits for a collection. The settings screen asks these questions every time it is shown, so the handles accumulate
over a session.

The same module already reads a listing the closed way at four sites (`BasemapManager.java:896`, `:922`, `:927`,
`OSMScoutClient.java:171`), so the six are a drift from the module's own shape and not a missing convention.

## The fix

One shape, six sites: the stream is the resource of a `try` block.

```java
try (java.util.stream.Stream<Path> entries = Files.list(basemapDir)) {
    return entries.anyMatch(p -> …);
}
```

and for a walk whose result is one number, the value is computed inside the block (`getInstalledBasemapInfo` keeps its
two walks in two blocks because a stream is consumed once). No signature, no field, no API and no behaviour changes:
a closed stream that has already produced its last element is the same stream the caller saw, minus the descriptor.

`guidelines/Design.md`, section 12 "General engineering principles", gains the rule the ten sites now keep, because the
section is where a principle of this kind belongs and no section stated it: `tools/look.sh
'try-with-resources|AutoCloseable|descriptor' --path guidelines/Design.md` returned no match before this change.

## What the case proves, and what it does not

The case is `BasemapManagerInstalledTest.theInstalledBasemapQueriesCloseTheStreamsTheyOpen`, and the two probes that
decide what it measures are kept beside it:

- `evidence/probe-only-list-unfixed.log` — all six fixed except the listing behind `isBasemapInstalled`: red, with
  the same reading the unfixed tree gives, `100 rounds of the three queries leave 200 descriptor(s) open`. The one
  early-stopping listing carries the leak the case measures.
- `evidence/probe-only-info-walks-unfixed.log` — all six fixed except the two walks of `getInstalledBasemapInfo`:
  **green, 0 failures**. A walk drained to its last element closes its own directory stream when the traversal ends,
  so those two sites leak nothing today and the case cannot measure them.

A seventh case was written for the delete arm and withdrawn: `deleteBasemap` was mutated back to the leaking walk and
the case stayed green for the same reason — `deleteDirectory` drains its walk. It is not in the delta, because a case
that passes with the production change removed asserts nothing. The same reading applies to `cleanupDirectory`, whose
path a host case cannot drive at all: it is reached only after `nativePrepareMapDirectory`, which in this module
fails with `UnsatisfiedLinkError` (the same class of failure `MapDownloadManagerWorkerFailureTest` documents).

Those four sites are still in the delta, and the reason is the item's own measurement rather than a leak the suite can
see: the sensor's bound is **0** for `java:S2095`, so a site left unclosed keeps the item red whoever drains it later.
What the delta claims is therefore exact — the descriptor's lifetime is owned by the code that opened it — and what it
does not claim is that four of the six sites were leaking.

## Blast radius

Two Java files in `:osmscout-client-java` (`BasemapManager.java`, `MapDownloadManager.java`) and one guideline
bullet. No public signature, no field, no dependency, no resource, no string. The queries answer the same values on
the same trees; the delete removes the same paths in the same order. Nothing on this module's API is touched, so no
caller — the app, the auto module or the submodule's own sources — sees a difference. `MapDownloadManager`'s cleanup
runs on the downloads' own threads and the streams were already abandoned there, so a `close` cannot now race a
reader that never existed.

## Rollback

Revert the two file hunks and the guideline bullet: the previous shape is the base `b1ed5f0` text exactly, and the
red case turns red again with the same reading (`200 descriptor(s) open`), which is what the base measurement above
is.

## Alternatives the evidence eliminated

- **Close only the listing that leaks** — leaves five of the six findings the sensor counts, so the item stays red.
- **Leave the four drained walks alone and argue they are safe** — true of the leak and false of the measurement: the
  rule the sensor applies and the rule the module already keeps at `:896`, `:922`, `:927` and `OSMScoutClient.java:171`
  is that the opener closes, not that the iterator finishes.
- **Release on a later collection** (an unclosed stream, a `Cleaner`, a shutdown hook) — the handle is then owned by
  nobody, which is the state the finding names; the queries would still answer correctly while the process died of
  descriptors.
- **A helper that closes for the callers** — six call sites, four already correct, so a helper would have to be
  introduced beside the four sites that do it inline and would move the rule one hop away from the code that opens
  the stream.
