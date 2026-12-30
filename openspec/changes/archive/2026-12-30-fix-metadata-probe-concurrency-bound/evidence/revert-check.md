# Revert-check — shared metadata probe bound

## Mutation

One production mutation changed `MetadataProbeLimiter.DEFAULT_PERMITS` from `4` to `5`, with a
`REVERT-CHECK MUTATION` marker. The marker was removed by the exact reverse edit. A search of
`core/src` and `app/src` found no remaining marker.

## Failing run

- `MapUpdateCheckTest.concurrentInstalledRegionComparesStayWithinTheBound`: `tests=1 failures=1`,
  assertion `four installed regions are compared concurrently expected:<4> but was:<5>`.
  XML: `red-core-MapUpdateCheckTest.xml`.
- `MapManagerRepositoryTreeTest.concurrentLeafProbesStayWithinTheBound`: `tests=1 failures=1`,
  assertion `four leaf metadata probes are in flight expected:<4> but was:<5>`.
  XML: `red-app-MapManagerRepositoryTreeTest.xml`.

Both cases failed at the assertion describing the bound, not in fixture setup.

## Restored run

- `MapUpdateCheckTest.concurrentInstalledRegionComparesStayWithinTheBound`: `tests=1 failures=0 errors=0`,
  timestamp `2026-12-30T19:14:16.186Z`. XML: `green-core-MapUpdateCheckTest.xml`.
- `MapManagerRepositoryTreeTest.concurrentLeafProbesStayWithinTheBound`: `tests=1 failures=0 errors=0`,
  timestamp `2026-12-30T19:14:28.193Z`. XML: `green-app-MapManagerRepositoryTreeTest.xml`.

Core run: `36 actionable tasks: 14 executed, 22 up-to-date`.
App run: `122 actionable tasks: 30 executed, 92 up-to-date`.
