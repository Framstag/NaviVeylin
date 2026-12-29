# Proposal — a cleartext repository URL is refused at source selection when the build refuses cleartext

LOOP-ROUTE: guidelines/Design.md §3

## Why

**Root cause.** `MapManagerViewModel.selectSource`
(`app/src/main/java/com/naviveylin/platform/mapmanager/MapManagerViewModel.kt:662`) resolves the
requested repository source and applies or plans the switch without consulting the active build's
transport policy, whose only check lives on the request path in `HttpUrlFetcher.policyRefusal`
(`app/src/main/java/com/naviveylin/data/HttpUrlFetcher.kt:173`). An `http://` repository URL is
therefore accepted as the active source in a shipped build whose `NetworkSecurityPolicy` refuses
cleartext, and every later fetch fails with `CleartextBlocked` (issue #1795).

**Evidence, verified against the tree (issue #1795).** The shipped transport policy refuses
cleartext (`app/src/main/res/xml/network_security_config.xml`: `cleartextTrafficPermitted="false"`,
enforced by `checkCleartextTransportPolicy` in `app/build.gradle.kts:526`); only the debug overlay
(`app/src/debug/res/xml/network_security_config.xml`) may permit it. `MapSourceRegistry` exposes no
policy question, `RepositoryFetcher` has no policy seam, and `selectSource` has no policy check.

**The red test.** `MapManagerSourceSwitchPlanTest#aCleartextRepositorySourceTheBuildRefusesIsNotActivated`
fails on HEAD: an `http://` source whose host the active policy refuses still becomes pending and
would delete the installed map. XML: `tests="10" failures="1"` (`2026-12-29T14:34:49.799Z`,
`evidence/red-TEST-MapManagerSourceSwitchPlanTest.xml`). The mutation that removes the policy check
from selection fails both new cases (`tests="11" failures="2"`,
`evidence/mutation-TEST-MapManagerSourceSwitchPlanTest.xml`); the restored tree is green
(`tests="11" failures="0"`, `evidence/green-TEST-MapManagerSourceSwitchPlanTest.xml`).

**Owning capability and guideline.** `openspec/specs/map-source-selection/spec.md` owns source
selection and the unencrypted-source mark; this change modifies "An unencrypted repository source is
marked as such" and adds "Selecting a cleartext repository source respects the active build's
transport policy". `guidelines/Design.md` §3 owns the ViewModel error-state rule ("every async
operation surfaces an explicit, user-actionable error state", `guidelines/Design.md:71`). The fix
implements that rule; no guideline text changes, so no guideline edit is owed.

**Surface counted before the plan.** surface: 2 cases added, 1 test helper extended, 3 production
types + 1 interface method + 2 string resources over 8 files —
`tools/look.sh 'cleartextRefused|isCleartextPermitted|isCleartextTrafficPermitted|cleartextPermitted' --path app`
prints `LOOK: 15 matches in 6 files`, and the same pattern over `core` prints `LOOK: 1 matches in 1
files` (`RepositoryFetcher.kt:40`).

## What Changes

- **`RepositoryFetcher` gains a policy seam.** `isCleartextPermitted(host: String): Boolean`
  defaults to `false`, so a test double that serves no transport never claims permission.
- **`HttpUrlFetcher` implements the seam** by exposing the same `cleartextPermitted` lambda its
  request path consults (`NetworkSecurityPolicy.isCleartextTrafficPermitted(host)` by default).
- **`MapSourceRegistry.cleartextRefused(baseUrl)`** normalises the URL, returns `false` for an
  encrypted or host-less value, and otherwise asks the fetcher's policy seam for the host.
- **`MapManagerViewModel.selectSource` consults the policy before planning or applying a switch**
  and, when refused, reports `source_switch_cleartext_blocked` with the normalised URL and returns
  without changing the active source, persisting the selection, opening a dialog or deleting data.
- **English and German strings** name the refusal and the unchanged source.
- **Two cases** in `MapManagerSourceSwitchPlanTest` cover a refusing build (source not activated,
  nothing deleted, explanation shown, selection not persisted) and a permitting build (switch
  proceeds and persists), the latter keeping the debug overlay path working.

## Non-goals

- No change to the source test action, which already reports `source_test_cleartext_blocked`.
- No change to the shipped or debug transport configuration files.
