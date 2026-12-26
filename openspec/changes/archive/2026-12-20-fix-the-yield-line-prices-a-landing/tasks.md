# Tasks

## 1. The cases that read the price (spec `agent-issue-loop`, "The yield line prices a landing")

- [x] 1.1 `tools/loop/tests/cases/report.sh`: `report#theYieldLinePricesALanding` — two items, one closed and one
      blocked, each whose event stream reports 1 000 000 tokens, so the line must read `tokens per landed item
      2 Mtok` (the run's two items over its one closure, not the closed item's own 1). Declared in
      `tools/loop/tests/loop-case-index.sh` and dispatched there, with `# files: tools/loop/report.sh
      tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json`.
- [x] 1.2 `tools/loop/tests/cases/report.sh`: `report#aRunThatLandedNothingPricesNoLanding` — one item skipped, its
      stream reporting spend, so the line must read `tokens per landed item -` and not `0`. Declared and dispatched
      beside 1.1.
- [x] 1.3 The declaration check the gate's plan puts first: `bash tools/loop/tests/loop-selftest.sh --case-files`
      reads the two first-line declarations before any suite runs.
- [x] 1.4 Red on HEAD: `bash tools/loop/tests/loop-selftest.sh --case 'report#theYieldLinePricesALanding'` and its
      sibling on base `49b9e8fa`, before the figure exists — both FAIL on the absence of the clause.

## 2. The figure (spec `agent-issue-loop`, "The yield line prices a landing")

- [x] 2.1 `tools/loop/report.sh:285-311`: one `jq` figure before the three endings — the sum of `.items[].metrics.tokens`
      (`input + output + cacheRead + cacheWrite`, the sum `:335` and `:626` already use) over `closed` — printed in Mtok as the
      `by epic:` line prints a sum, `-` where nothing landed or no item reported tokens, with the rule above it: the
      ratio the item states, why the numerator is the run's own items, and why the dash is not a zero.
- [x] 2.2 The same file's three printfs (`:303`, `:306`, `:310`): the clause `· tokens per landed item %s` after
      `of which adopted %s`, with the figure in each ending's argument list.
- [x] 2.3 `tools/loop/state-run.sh:146`: the same clause on the live `show`'s `progress` line, so the two readers of one
      fact say the same thing — the split beside it is already printed by both.
- [x] 2.4 Green: the two cases pass, every existing assertion of the yield line
      (`tools/loop/tests/cases/report.sh:222`, `:311`, `:314`, `:317`, `:330`) still passes, and so does the
      assertion of the `show` line (`:317`).

## 3. The falsification

- [x] 3.1 `tools/loop/tests/loop-mutations.sh`: record `1077.1` removes the clause from the printed line; the case
      that reads the price fails, and the file is restored byte-for-byte.
      — `--only '1077.1'` → `RED 1077.1`, restore, green again.

## 4. The rule the line is

- [x] 4.1 `guidelines/Backlog.recipes.md`, its section "Leftovers, the report and the queue": it states the price
      beside the count — the clause, the sum and
      the divisor, the dash, and the command that takes a run's figure from its state file — so a reader who wants it
      no longer divides by hand.
- [x] 4.2 The structural check for this delta (it compiles nothing): `bash tools/loop/evidence-check.sh
      openspec/changes/fix-the-yield-line-prices-a-landing --root .` reports nothing, and `tools/check-doc-routes.sh`
      still accepts the row that routes to that section.

## 5. The record

- [x] 5.1 The evidence: the red and green case logs and their JUnit XML, the mutation log, the measure block, copied
      into `openspec/changes/fix-the-yield-line-prices-a-landing/evidence/` and into the item's directory.
- [x] 5.2 The change's classification row in `tools/feature-list/specs.json` for the requirement this delta introduces.
- [x] 5.3 `openspec archive --yes` with the delta merged, then the gate once.
