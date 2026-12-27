# Gate red attribution — item #1747

Gate line (run once, quoted verbatim; source: `evidence/gate-output-tail.txt`):

```
LOOP-GATE: tests=67 failures=5 errors=1 (bash tools/check-gate-coverage.sh 17s, ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache 523s, ./gradlew :app:assembleMobileDebug --no-build-cache 9s, bash tools/gen-feature-list.sh --check-classification 10s, tools/check-doc-values.sh 1s, tools/tests/check-doc-values-selftest.sh 1s, tools/check-doc-routes.sh 3s, tools/tests/check-doc-routes-selftest.sh 20s, tools/mutate.sh --mutations tools/tests/check-doc-routes-mutations.json --list 0s, tools/check-rule-routes.sh 11s, tools/tests/check-rule-routes-selftest.sh 13s, tools/mutate.sh --mutations tools/tests/check-rule-routes-mutations.json --list 1s, tools/check-todo-references.sh 4s, tools/check-openspec-hygiene.sh 3s, tools/tests/check-openspec-hygiene-selftest.sh 2s) — failing: bash tools/check-gate-coverage.sh tools/tests/check-rule-routes-selftest.sh
```

Two failing steps, both `LOOP-GATE-BASERED-UNMEASURED` (no clean tree at `667a57ae0f1f` to measure the base red in):

- `bash tools/check-gate-coverage.sh` — names 4 unlisted `tools/` paths
- `tools/tests/check-rule-routes-selftest.sh` — 5 of 14 fixture cases fail, each `check-rule-routes: the tree holds no path — nothing to match a glob against` (exit 2)

## Why neither touches this change

This change edits only: `architecture/structure.tsv`, the new `architecture/src/test/.../CorePlatformDiagnosticsSplitTest.kt`, three moved `core/src/main/java/com/naviveylin/core/{platform,diagnostics/platform}/` files, their readers (`NaviVeylinApp.kt`, `AboutDialog.kt`, `RouteRowCensusDeviceTest.kt`, `DiagnosticsPlatformTest.kt`) and its `openspec/changes/` directory — per `tasks.md` §1–§3. No `tools/` path.

## Proof it was red without this work

From `evidence/gate-output-tail.txt` — the gate child reran both steps on the untouched project tree (change lives only in this worktree; main tree `git status` shows ` M tools/loop/layout.tsv` alone):

```
=== main tree selftest tail ===
FAIL  routes#theMapResolvesAndEveryRuleIsReached — … got exit 2: check-rule-routes: the tree holds no path — nothing to match a glob against
FAIL  routes#aDocumentNoGlobNamesIsReported — … got exit 2: …
FAIL  routes#aGuidelineRouteCarryingAnotherDocumentIsReported — … got exit 2: …
FAIL  routes#aGlobMatchingNoTrackedPathIsReported — … got exit 2: …
FAIL  routes#aRuleNoGlobReachesIsReported — … got exit 2: …
check-rule-routes-selftest: 5 of 14 cases failed
main-exit=
=== main git status ===
 M tools/loop/layout.tsv
```

Gate child's closing answer (same file):

> Gate ran once, red. Both reds are `LOOP-GATE-BASERED-UNMEASURED` — gate could not find a clean tree at `667a57ae` to measure them (project tree carries uncommitted `tools/loop/layout.tsv`), and both reproduce unchanged on the untouched project tree.
>
> NOTE: gate's two failing steps are pre-existing: `bash tools/tests/check-rule-routes-selftest.sh` fails the same 5 of 14 fixture cases (`the tree holds no path — nothing to match a glob against`) on the untouched main tree, and `bash tools/check-gate-coverage.sh` names the same 4 unlisted `tools/` paths there. Gate gradle suite passed (`./gradlew test … 523s`, `:app:assembleMobileDebug` 9s).

The gate's own tree steps over this change's paths passed: `tools/check-rule-routes.sh` (`every glob matches the tree and all 699 named rule(s) are reached`), `tools/check-openspec-hygiene.sh`, `tools/check-doc-routes.sh`, `tools/check-todo-references.sh`, the gradle suite and `:app:assembleMobileDebug`.

Waived clause recorded for the run as `LOOP-GATE-WAIVED` in the tail report; suite named: `tools/tests/check-rule-routes-selftest.sh`.
