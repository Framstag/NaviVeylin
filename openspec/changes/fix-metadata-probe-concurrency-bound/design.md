# Design

LOOP-ROUTE: guidelines/Design.md §4

## Root cause

Repository metadata fetches have two independent execution paths: `MapUpdateChecker.check()` compares
installed regions serially, while `MapManagerViewModel.probeLeavesUnder()` launches one coroutine per leaf.
Neither path owns a common limit for metadata fetches, so the number of in-flight probes is determined by
the caller rather than by the repository protocol.

## Fix

Introduce one core `MetadataProbeLimiter`, a suspendable four-permit semaphore. `MapUpdateChecker` and
`RepositorySource` receive the same limiter instance. The update checker launches regional comparisons
concurrently, and every metadata request runs while holding a permit. Repository metadata reads used by
`MapManagerViewModel` use the same limiter, so leaf expansion and update checks share the process-wide
four-probe ceiling rather than each receiving a private allowance.

The limiter is injected as a singleton at the application boundary. Core tests can construct a limiter
directly; production wiring gives `MapUpdates` and `MapSourceRegistry` the same instance, and the registry
passes it to every `RepositorySource` it creates.

## Ordering and failure behavior

Regional comparison results retain installed-directory order by collecting completed deferreds in input
order. A failed metadata request remains an `Unknown` region item, as before. The limiter releases its
permit in a `finally` path, so a failed or cancelled probe does not consume capacity. Existing cancellation
and exception behavior of the underlying fetcher is unchanged.

## Blast radius

Repository metadata reads only. Region-index reads, basemap manifest reads, map downloads, and map
installation are outside this limiter. No persisted state, wire format, or public repository protocol
changes.

## Rollback

Remove the limiter injection and the concurrent comparison/permit calls. Existing serial behavior and
existing fetcher contracts remain valid.

## Alternatives eliminated

- **Bound only the view-model leaf path**: leaves would be capped, but daily installed-map comparisons would
  still have no shared policy; the owner decision names both paths.
- **Give each path its own four-permit limiter**: two paths could run eight probes together, violating the
  shared bound.
- **Limit only the number of launched coroutines**: this would not bound actual in-flight fetches, which is
  the failure mode and the measured invariant.
- **Use a fixed thread pool**: it changes execution substrate without expressing the repository metadata
  invariant and risks blocking unrelated work.
