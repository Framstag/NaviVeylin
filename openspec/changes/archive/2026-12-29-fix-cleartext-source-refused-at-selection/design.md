# Design — a cleartext repository URL is refused at source selection when the build refuses cleartext

LOOP-ROUTE: guidelines/Design.md §3

## Root cause

`MapManagerViewModel.selectSource`
(`app/src/main/java/com/naviveylin/platform/mapmanager/MapManagerViewModel.kt:662`) resolves a
repository source and goes straight to `switcher.plan(resolved)` and `applySourceSwitch`; it never
asks the transport policy that `HttpUrlFetcher.policyRefusal`
(`app/src/main/java/com/naviveylin/data/HttpUrlFetcher.kt:173`) applies on the request path. The
policy seam on `HttpUrlFetcher` (`cleartextPermitted`, `HttpUrlFetcher.kt:51`) is private to the
fetcher, so the ViewModel and `MapSourceRegistry` cannot see it. In a shipped build the policy
refuses cleartext, yet `http://` becomes the active source, and every later fetch fails with
`CleartextBlocked` (issue #1795).

## The single fix

One policy question, propagated up the existing seams:

1. `RepositoryFetcher.isCleartextPermitted(host)` (`core/src/main/java/com/naviveylin/core/mapsource/port/RepositoryFetcher.kt:40`)
   defaults to `false`.
2. `HttpUrlFetcher.isCleartextPermitted(host)` (`app/src/main/java/com/naviveylin/data/HttpUrlFetcher.kt:56`)
   delegates to the existing `cleartextPermitted` lambda, the same seam its request path uses, so the
   platform `NetworkSecurityPolicy` and the debug overlay are honoured without a second policy read.
3. `MapSourceRegistry.cleartextRefused(baseUrl)`
   (`app/src/main/java/com/naviveylin/mapsource/MapSourceRegistry.kt:112`) normalises the URL, returns
   `false` for a non-`http` or host-less value, and returns `!fetcher.isCleartextPermitted(host)`
   otherwise.
4. `MapManagerViewModel.selectSource` (`MapManagerViewModel.kt:677`) checks
   `resolved.isRepository && sourceRegistry.cleartextRefused(resolved.baseUrl)` before planning,
   sets `error` from `R.string.source_switch_cleartext_blocked` with the normalised URL, and returns
   without touching the active source, the pending plan, the settings or installed data.

## Blast radius

Eight files: `RepositoryFetcher.kt`, `HttpUrlFetcher.kt`, `MapSourceRegistry.kt`,
`MapManagerViewModel.kt`, `values/strings.xml`, `values-de/strings.xml`,
`MapManagerSourceSwitchPlanTest.kt`, `MapManagerViewModelTestFactory.kt`, plus this change directory
and the two string rows. The change adds two test cases and extends the offline test fetcher with a
policy lambda; no existing scenario is removed.

## Rollback

Revert the eight-file diff. No persistent schema or stored setting changes: a previously persisted
`http://` source is still readable, and reverting restores the prior activation behaviour without a
migration.

## Alternatives eliminated

- **Check the policy in the screen composable** — the screen can only react to a click; the switch
  is applied in the ViewModel's coroutine and could be invoked from tests or other callers, so the
  decision belongs beside `selectSource`.
- **Hard-code `NetworkSecurityPolicy` in `MapSourceRegistry`** — that would bypass the existing
  `HttpUrlFetcher.cleartextPermitted` test seam and the debug overlay's policy, and would make the
  decision untestable on the JVM. The fetcher seam is the single source of policy truth.
- **Let the switch apply and rely on the next fetch failing** — that deletes the installed maps and
  persists an unusable source, which is the reported defect.
- **Gate the source test instead of selection** — the test already reports `source_test_cleartext_blocked`;
  the reported gap is that selection still accepts the URL after that outcome.

## Guidelines

`guidelines/Design.md` §3 owns the ViewModel error-state rule ("every async operation surfaces an
explicit, user-actionable error state", `guidelines/Design.md:71`). This fix conforms to it; no new
or changed rule is introduced, so the guideline owes no edit.
