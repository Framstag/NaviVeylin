# Gate waiver attribution — `tools/check-openspec-hygiene.sh` (item #1339, tail, phase F)

The gate ran once; this file records why its one failing step is not this change's. Full step output: `evidence/gate-output.txt` (copy of the run's `items/1339/worker-tail-report-gate-output.txt`).

## The gate line, as handed over

```
tests=67 failures=0 errors=1 (./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache 402s, ./gradlew :app:assembleMobileDebug --no-build-cache 4s, bash tools/gen-feature-list.sh --check-classification 4s, tools/check-doc-values.sh 0s, tools/tests/check-doc-values-selftest.sh 1s, tools/check-doc-routes.sh 1s, tools/tests/check-doc-routes-selftest.sh 10s, tools/mutate.sh --mutations tools/tests/check-doc-routes-mutations.json --list 0s, tools/check-rule-routes.sh 5s, tools/tests/check-rule-routes-selftest.sh 7s, tools/mutate.sh --mutations tools/tests/check-rule-routes-mutations.json --list 1s, tools/check-todo-references.sh 2s, tools/check-openspec-hygiene.sh 1s, tools/tests/check-openspec-hygiene-selftest.sh 2s) — failing: tools/check-openspec-hygiene.sh
```

## What the failing step printed (gate-output.txt, step output lines 546–549)

```
546-gate: tools/check-openspec-hygiene.sh
547:::error file=openspec/changes/fix-the-compiled-step-is-the-command-its-path-asks/.openspec.yaml::no 'x-issue:' field and no 'fix-issue-<N>-' name — …
548:::error file=openspec/changes/fix-the-spend-joins-the-outcome/.openspec.yaml::no 'x-issue:' field and no 'fix-issue-<N>-' name — …
549:::error file=openspec/changes/fix-the-yield-line-prices-a-landing/.openspec.yaml::no 'x-issue:' field and no 'fix-issue-<N>-' name — …
```

Three `::error` lines, all of them `.openspec.yaml` files inside **other** open changes. Neither this change nor its delta nor its spec is named.

## Not this change's paths

- This change is archived as `openspec/changes/archive/2026-12-16-fix-the-finished-cases-screen-is-joined-before-main/`; its own `.openspec.yaml` declares `schema: spec-driven / created: 2026-12-16 / x-issue: 1339` and is **not** among the three findings.
- `tasks.md` of this change names none of the three directories.
- The check's own remaining output at the gate stayed green: `Every capability spec states its Purpose.` and `Shipped spec requirements over the 500-character bound: 289 (baseline 289).`

## Red before this work

- `items/1402/worker-report.md` (earlier item, same day, gate against the same run base): *"The hygiene step's 3 errors name three changes that exist at the base commit — base-red, not this change's."* — the same three directories, already failing this step before this item's work began (this change's red test is `2026-12-16T20:40:04.849Z`; item #1402's and #1414's records predate it — the base-red measurement `2026-12-16T12:48:10Z` exits 1, held in `.pi/issue-loop/base-red-cache/`).
- `items/1414/worker-tail-report.md` closed over this same step (`tests=67 failures=0 errors=1 — failing: tools/check-openspec-hygiene.sh`) with `LOOP-GATE-WAIVED` naming these same directories as other changes' open deltas, `LOOP-GATE-WAIVED-SUITE: tools/check-openspec-hygiene.sh`.
- This gate's own base line, quoted from the gate output: `LOOP-GATE-BASERED-MEASURE:tools/check-openspec-hygiene.sh — measuring this step on ac8195e45a03 …` / `state: base state of tools/check-openspec-hygiene.sh recorded — 0 case(s) red at ac8195e45a03` — the check's own declared cases were green at base; the live findings are open-change directories outside this delta.

## Stays red after this work

- The findings concern three files this change never writes and never edited; the gate ran after the change was completed and archived, and named only those three directories.
- Both trees now hold **no** open `fix-the-*` change at all (`ctx_glob fix-the-*` over `openspec/changes/`: 0 of 15 169 files walked in the change root, 0 of 15 157 in the project) — the directories left the tree without this change touching them, which nothing in this change's plan, tasks or evidence does.

## The check's own cases, green at the gate

```
gate: tools/tests/check-openspec-hygiene-selftest.sh
check-openspec-hygiene-selftest: all 14 cases passed (throwaway OpenSpec trees, no Gradle)
```
