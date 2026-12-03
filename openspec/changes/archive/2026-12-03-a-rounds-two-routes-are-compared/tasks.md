# Tasks — a round's two routes are compared

- LOOP-ROUTE: guidelines/BacklogTooling.md §9

## 1. The comparison

- [x] 1.1 `tools/loop/lib.sh`: `loop_route_set` (the `doc §id` pairs a file or directory carries, sorted and unique),
      `loop_route_text` (one side, `§5` where both sides name one document and `<doc> §5` where they do not) and
      `loop_route_divergence` (the one line naming both sides, empty when they agree or either side names nothing).
- [x] 1.2 Declare the three in `tools/loop/layout.tsv`'s `lib.sh` row, which `driver#anOwnedFunctionIsInItsOwnersFile`
      reads in both directions.

## 2. The record

- [x] 2.1 `tools/loop/run.sh`: compare the round's two sets once its answer has arrived — the worker report whose own
      line is the worker's side, the reviewer report whose answer names the derived one — and carry the line into every
      `done` arm (`done`, `falsified`, `skipped`, `cut`, `blocked`), the round-2 rework report replacing the first.
- [x] 2.2 `tools/loop/state.sh`: `done --route-divergence TEXT` records `metrics.routeDivergence` as one line or `null`,
      refuses a value carrying a newline, and keeps the field on a second account of the same item.

## 3. The line the reader gets

- [x] 3.1 `tools/loop/report.sh`: print `route divergence: <n> of <reviewed> reviewed item(s) · #<i> <both sides>` beside
      the route count, and nothing where no round recorded a difference.
- [x] 3.2 `tools/loop/prompts/reviewer.md`, item 7: ask for the derived set in the worker's own anchored form, and say
      that the set is the map's and not one the reviewer chose.

## 4. The case

- [x] 4.1 `run#aDivergentRouteIsPrintedBesideTheVerdict`: the two sets differ (`§5` against `§7`) → the item still closes
      as `done`, the record names both, the report prints the line; the two agree → `null` and no line.
- [x] 4.2 Register it in `tools/loop/tests/cases/run-8.sh`'s own case list and in `tools/loop/tests/loop-case-index.sh`.
- [x] 4.3 `prompt#thePhasePromptsCarryTheirOwnRoute` asserts the reviewer skeleton carries the anchored line and names
      the derivation it comes from.

## 5. The falsification

- [x] 5.1 Red before the fix: the case fails on its own first assertion (`expected 'worker §5 · reviewer §7', got
      'null'`).
- [x] 5.2 `977.1` in `tools/loop/tests/loop-mutations.sh`: the arm that reads two sets that agree as no difference
      inverted, so an agreeing round is printed as a difference against itself.

## 6. The suite, then the gate

- [x] 6.1 `loop-selftest.sh --case run#aDivergentRouteIsPrintedBesideTheVerdict` — `PASS`.
- [x] 6.2 `loop-selftest.sh --case prompt#thePhasePromptsCarryTheirOwnRoute` — `PASS`; `driver#everyEngineScriptIsInTheTable`,
      `driver#noEngineFileExceedsItsBound`, `driver#anOwnedFunctionIsInItsOwnersFile`, `driver#everyEngineFileHasOneOwner`,
      `driver#theSourceOrderIsDeclared` — `PASS`.
- [x] 6.3 `bash tools/check-portability.sh` — `OK`.
- [x] 6.4 The gate once, over the tree this change leaves: `bash tools/loop/gate.sh --base 25ffc7bd` in a checkout of
      `f67ec64f` — `tests=1434 failures=0 errors=0`, the `--from-git` step 1538 s. The first gate of the night read
      `failures=0 errors=1` because that step overran the profile's 1800 s bound under the neighbouring session's load,
      and the same suite run alone on the idle machine passed all 620 of its cases in 1523 s.