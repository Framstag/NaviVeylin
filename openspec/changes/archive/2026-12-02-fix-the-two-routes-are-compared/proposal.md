# The two routes an item is read against are compared

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7a

## Why

The worker states the guideline section it worked against in a `LOOP-ROUTE:` line
(`tools/loop/prompts/worker.md`, #1081), and the reviewer derives the sections a diff owes from the Documentation
Map — and states none of them. `tools/loop/prompts/reviewer.md:98-102` (its step 7) tells the reviewer to derive the
reading set with `bash tools/check-rule-routes.sh --diff <range>` and never to say what that set was, so the run
holds one route and no second one to read it against: `routeDivergence` appears nowhere in the tree, and no case of
the name this item records exists. Measured position 2026-11-28: the worker's half is delivered (`LOOP-ROUTE:` at
21 sites, the share line in `tools/loop/report.sh`), the reviewer's half absent.

The consequence is that "the guideline was used" is a self-report from both ends. A change written against
`guidelines/Build.md` §2 and graded against §4 passes, and the misroute the review exists to name is invisible.
The recorded cross-tabulation carries no signal for exactly this reason (43 % round-1 pass on items citing a
section against 46 % on items that do not): the number that would carry one is the comparison, and it is not taken.

## What changes

1. **The reviewer states its set.** `tools/loop/prompts/reviewer.md` step 7 gains the rule, and its report block
   gains the line: one `LOOP-ROUTE: <doc> §<id>` per derived section, directly above `LOOP-BLOCKING:`, the form the
   worker's report block already carries.
2. **The run compares the two.** `tools/loop/lib.sh` gains `loop_route_lines_file` (the anchored line reader applied
   to a file rather than a change directory), `loop_route_pairs` (both answers as `<doc> §<id>`, sorted unique) and
   `loop_route_divergence` (`""`, or `worker §2 · reviewer §4`). `tools/loop/run.sh` calls it once the round's answer
   arrived and records the answer, gating nothing.
3. **The answer is recorded and printed.** `metrics.routeDivergence` in the item's record (`tools/loop/state.sh`),
   printed in the item's row of the run's per-item table (`tools/loop/state.sh`, `cmd_show`), beside the verdict the
   item ended on.
4. **One case:** `run#aDivergentRouteIsPrintedBesideTheVerdict` — the comparison names both sets, a silence is not an
   agreement, a divergent item is still closed and its row carries the line, and an item whose two answers agree
   prints none.

Surface, counted with `tools/look.sh 'routeDivergence'` and `tools/look.sh 'loop_route_divergence'`: 2 cases added
(the one case above, red first, and the registry rows that reach it), 0 rewritten, 0 fixtures realigned. The rule's
own text stands in `tools/loop/prompts/reviewer.md` and `tools/loop/lib.sh`, and no case asserted it before.
