# Gate red attribution — item #1335 (tail, phase F)

Gate run once by the gate child, 2026-12-16; never re-run. Its line:

```
LOOP-GATE: tests=67 failures=0 errors=1 (./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache 425s, ./gradlew :app:assembleMobileDebug --no-build-cache 15s, tools/check-compose-sandbox-rule.sh 2s, tools/tests/check-compose-sandbox-rule-selftest.sh 0s, bash tools/gen-feature-list.sh --check-classification 6s, tools/check-doc-values.sh 0s, tools/tests/check-doc-values-selftest.sh 0s, tools/check-doc-routes.sh 2s, tools/tests/check-doc-routes-selftest.sh 9s, tools/mutate.sh --mutations tools/tests/check-doc-routes-mutations.json --list 0s, tools/check-rule-routes.sh 4s, tools/tests/check-rule-routes-selftest.sh 6s, tools/mutate.sh --mutations tools/tests/check-rule-routes-mutations.json --list 0s, tools/check-todo-references.sh 2s, tools/check-openspec-hygiene.sh 0s, tools/tests/check-openspec-hygiene-selftest.sh 1s) — failing: tools/check-openspec-hygiene.sh
```

## The failing output (read from `items/1335/gate.log:586-591`, copied here as `gate.log`)

```
gate: tools/check-openspec-hygiene.sh
::error file=openspec/changes/fix-the-compiled-step-is-the-command-its-path-asks/.openspec.yaml::no 'x-issue:' field and no 'fix-issue-<N>-' name — …
::error file=openspec/changes/fix-the-spend-joins-the-outcome/.openspec.yaml::no 'x-issue:' field and no 'fix-issue-<N>-' name — …
::error file=openspec/changes/fix-the-yield-line-prices-a-landing/.openspec.yaml::no 'x-issue:' field and no 'fix-issue-<N>-' name — …
Written before the field was required (created before 2026-11-19), reported rather than refused: openspec/changes/settings-taxonomy-and-surface=2026-11-14.
Every capability spec states its Purpose.
Shipped spec requirements over the 500-character bound: 289 (baseline 289).
gate: tools/check-openspec-hygiene.sh — 0s
```

All three errors are `::error` lines on **other changes'** open `.openspec.yaml` deltas. None names this change;
this change's own `.openspec.yaml` carries `x-issue: 1335` (the base measurement of 2026-12-16T20:51Z lists
`openspec/changes/the-navigation-hint-names-what-the-route-passes=#1335` among every open change naming its issue,
and the base step was green: `LOOP-BASERED: tests=0 failures=0 errors=0 … failing:none`). The step's own selftest
passed in the same gate: `check-openspec-hygiene-selftest: all 14 cases passed`.

## Red before this work

The identical `::error` lines were already printed by earlier items' gates, before item #1335 started:

- `items/943/gate.log:1155` — `fix-the-compiled-step-is-the-command-its-path-asks`
- `items/1078/gate.log:274` — `fix-the-yield-line-prices-a-landing`
- `items/1115/gate.log:610` and `items/1141/gate.log:337` — `fix-the-spend-joins-the-outcome`
- `items/1141` events span 2026-12-16T14:37Z–18:07Z; its gate line
  (`items/1141/gate.log:828`): `tests=1026 failures=0 errors=1 … — failing: tools/check-openspec-hygiene.sh`.
  Items #943, #1078, #1115, #1141, #1204 all precede #1335.

## Red after this work

The same step was still red **after** this change was applied and archived, at this item's own gate (22:34Z,
`gate.log` above): `errors=1 — failing: tools/check-openspec-hygiene.sh`, with the identical three lines.
Later/concurrent items' gates quote them too: `items/1339/gate.log:548`,
`items/1393`, `items/1402`, `items/1414/gate.log:142` (`items/1414` gate line 155:
`tests=67 failures=0 errors=1 … — failing: tools/check-openspec-hygiene.sh`).

## Waived clause (carried in the tail report)

- `LOOP-GATE-WAIVED:` `tools/check-openspec-hygiene.sh` was red on three other changes' open `.openspec.yaml` deltas that carry no `x-issue:` field (`openspec/changes/fix-the-compiled-step-is-the-command-its-path-asks`, `openspec/changes/fix-the-spend-joins-the-outcome`, `openspec/changes/fix-the-yield-line-prices-a-landing`) — paths this change does not touch; it never names this change (its own `.openspec.yaml` reads `x-issue: 1335`), the identical `::error` lines were red before this work in the gates of items #943, #1078, #1115 and #1141, the step stayed red after this work at this gate, and the check's own selftest passed 14/14 in the same gate.
- `LOOP-GATE-WAIVED-SUITE:` `tools/check-openspec-hygiene.sh`

## Test results cited (in this `evidence/` and in `items/1335`)

- `red-guidance-place.xml` — `tests="2" failures="1" errors="0" timestamp="2026-12-16T22:34:18.417Z"` (byte-identical to `items/1335/red-guidance-place.xml`)
- `green-guidance-place.xml` — `tests="2" failures="0" errors="0" timestamp="2026-12-16T22:34:42.563Z"` (byte-identical to `items/1335/green-guidance-place.xml`)
- `gate.log` — the gate child's full record (copy of `items/1335/gate.log`), carrying the `LOOP-GATE` line above
