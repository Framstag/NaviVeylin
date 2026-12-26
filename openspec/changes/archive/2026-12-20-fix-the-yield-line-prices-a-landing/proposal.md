# Proposal — the yield line prices a landing

LOOP-ROUTE: guidelines/Backlog.recipes.md §7e

## Why

**Root cause.** The report's yield line is built from counts alone. `tools/loop/report.sh:147-160` reads `closed`,
`misdiagnosed`, `skipped`, `blocked` and `cut` out of the state, and the three endings that print the line
(`tools/loop/report.sh:286`, `:289`, `:293` at HEAD; `:303`, `:306`, `:310` after the change) print those counts, the adopted split and the budget — no figure divides
what the run spent by what it landed. The per-item tokens are already in the state (`metrics.tokens` is an object of
`input`, `output`, `cacheRead` and `cacheWrite`, produced by `tools/loop/state-readers.sh:13` and summed at
`tools/loop/report.sh:335` and `tools/loop/report.sh:626`), so the price of a landing exists in the record the report already reads and the line
that states a run's result does not carry it: `closed 5` reads the same for a run that spent 0.4 Mtok and one that
spent 40.

**Evidence, verified against the tree (issue #1077).** `tools/loop/report.sh:286` reads
`closed %s · mis-diagnosed %s · skipped %s · blocked %s · cut %s · of which adopted %s · budget left unknown: …` —
the shape the item quotes. That no reader of the line divides the spend is stated by the guideline section that owns
it (`guidelines/Backlog.recipes.md:2309`), which had to do the division by hand for the run of 2026-11-20:
"that state reports `closed 4` … 44.8 Mtok a closure over the four, 89.5 Mtok over the two the run authored". A
figure a section has to compute by hand for one archived run is the figure the report does not print.

**The red case.** `report#theYieldLinePricesALanding` (`tools/loop/tests/cases/report.sh`, declared in
`tools/loop/tests/loop-case-index.sh`) drives the real wrapper: a state of two items whose spend is written by their
own event streams — one closed and one blocked, 1 000 000 tokens each — and asserts that the yield line carries
`tokens per landed item 2 Mtok`. On HEAD the line carries no such figure, so the assertion fails on the absence.
`report#aRunThatLandedNothingPricesNoLanding` asserts the dash a figure nobody measured carries, never a zero.

**The figure, and what it is not.** It is the run's own items' tokens divided by the closures the run printed — the
ratio the item states as "a ratio over the run's own items" — in Mtok as the `by epic:` line prints a token sum,
and `-` where nothing landed or no item reported tokens.
It is not a quality measure of the code those items shipped, and two runs of different item mixes are not comparable
from this line alone.

**Owning capability and rule.** The capability is `agent-issue-loop`; the rule is the yield line as
`guidelines/Backlog.recipes.md`, its section "Leftovers, the report and the queue", states it ("The yield line says
which of those closures the run **worked**"),
which this delta extends with the price beside the count.

**Surface, counted** — `./tools/look.sh 'of which adopted'` (71 matches in 22 files):

    surface: 2 cases added, 0 rewritten, 0 fixtures realigned — ./tools/look.sh 'of which adopted'

Of those 71, the places that assert the line are `tools/loop/report.sh` (3 — the three printfs this delta edits),
`tools/loop/tests/cases/report.sh` (8 assertions, 3 of them new), `openspec/specs/agent-issue-loop/spec.md` (4 — the
adopted requirement's text and scenarios), `guidelines/Backlog.recipes.md` (3 — the section this delta extends),
`tools/loop/state-run.sh` (1 — the live `show` reader this delta edits) and `tools/loop/state-readers.sh` (2 — the
run report's `closed` line, which the item does not name and this delta does not touch); the archived changes' own
evidence is history and is not realigned. Every existing assertion of the line ends at `of which adopted N`, so the
figure is appended after it and rewrites none of them.

## What changes

- `tools/loop/report.sh`: the figure, computed once from the state with the sum the epic line already uses, and
  carried by all three endings of the yield line.
- `tools/loop/state-run.sh`: the same clause on the live `show`'s `progress` line, so the two readers of one fact say the
  same thing — the split beside it is already printed by both.
- `guidelines/Backlog.recipes.md`: the section that owns the line states the price beside the count, with the command
  that took it.
- `openspec/specs/agent-issue-loop/spec.md`: one ADDED requirement with two scenarios, one case each.
- `tools/loop/tests/cases/report.sh` + `tools/loop/tests/loop-case-index.sh`: the two cases, declared and dispatched.
- `tools/loop/tests/loop-mutations.sh`: one record disarming the figure, so the case that reads it is known to fail.

## What does not change

The item table, the run-level `spent` line and every existing assertion of the yield line. The figure is additive text
appended after `of which adopted N`.
