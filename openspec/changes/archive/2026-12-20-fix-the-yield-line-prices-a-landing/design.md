# Design — the yield line prices a landing

## Root cause

`tools/loop/report.sh:303`, `:306` and `:310` print the report's yield line from five counts, the adopted split and
the budget. Nothing in the line divides the run's spend by what it landed, although the state the report reads holds
each item's tokens (`metrics.tokens`, `tools/loop/state-readers.sh:13`) and the report already sums them twice
(`tools/loop/report.sh:626` for `by epic:`, `:335` for the item token column). A reader who wants the price of a
landing divides by hand — the guideline section that owns the line did exactly that for the run of 2026-11-20
(`guidelines/Backlog.recipes.md:2309`: "44.8 Mtok a closure over the four").

## The single fix

One figure, computed once before the three endings, and one clause added to each: the run's own items' tokens summed
over every item that reported them and divided by `closed`, printed in Mtok as the `by epic:` line prints a token
sum, `-` where `closed` is 0 or no item reported tokens.

The numerator is the run's **own** items and not only the landed ones: the item bounds the figure as "a ratio over the
run's own items", and the price of a landing is what the run paid to make one, including the items it could not land.
The denominator is `closed` as the line already counts it — the closures the run printed, adopted ones included —
because the line's other figures count that same set.

## Blast radius

- `tools/loop/report.sh` — the figure and the three printfs. Insertion is after `of which adopted N`, so no existing
  assertion of the line changes (they all stop there: `tools/loop/tests/cases/report.sh:222`, `:311`, `:314`, `:317`,
  `:330`).
- `tools/loop/state-run.sh:146` — the same clause on the live `show`'s `progress` line, which the split beside it is
  already printed by; the case that reads that line (`tools/loop/tests/cases/report.sh:317`) stops at
  `of which adopted 1` and is unchanged.
- `tools/loop/tests/cases/report.sh` — two cases.
- `tools/loop/tests/loop-case-index.sh` — two declarations and two dispatcher arms.
- `tools/loop/tests/loop-mutations.sh` — one record.
- `guidelines/Backlog.recipes.md`, its section "Leftovers, the report and the queue" — the rule the line is.
- `openspec/specs/agent-issue-loop/spec.md` — one requirement, two scenarios.

Not touched: the item table's columns, the `spent` line, and the archived changes. The item names the report's yield
line and quotes its text; the live `show` is added beside it because the split the section already states is printed
by both readers, and a price on one of two readers makes two lines of one fact.

## Rollback

Revert the commit. The figure is additive text appended after `of which adopted N`; no reader parses the line and no
case asserts a suffix after that point, so a reverted tree prints exactly today's line.

## Alternatives the evidence eliminated

- **A new line beside the item table** (`tokens per landing: …` next to `by epic:`). Eliminated: the item's finding is
  that the yield line — the one sentence a finished run says about how it ended — carries no price, and a figure on
  another line leaves the division to the reader exactly as today.
- **Reading the spend from `tools/loop-spend.py`'s record.** Eliminated: the report reads the state and git and never
  the event streams themselves (`tools/loop/report.sh:5-6`), and the state already holds the per-item tokens the
  figure needs; a second record would make the report depend on a file a `clean` removes.
- **Printing the figure as a raw integer.** Eliminated: the section's own division and the item table's token columns
  are read in Mtok, and a second precision on the same page is two numbers to compare.
- **Counting only the landed items' tokens.** Eliminated: the item states the ratio "over the run's own items", and a
  run that spent four items to land one is the case the figure exists to make visible.

## What the figure is not

It is not a quality measure of the code those items shipped, and a run of cheap items and a run of expensive ones are
not comparable from this line alone. The change adds no claim beyond the division.
