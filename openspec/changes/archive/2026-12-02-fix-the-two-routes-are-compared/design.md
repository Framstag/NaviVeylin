# Design — compare the worker's route with the reviewer's reading set

## Root cause, in one sentence

The reviewer never writes down the reading set it derived, so the run holds one route (`LOOP-ROUTE:`, the worker's,
#1081) and nothing to compare it with — and a comparison that has no second operand cannot print a divergence.

## The single fix

Two answers, one comparison, one recorded line:

- `tools/loop/prompts/reviewer.md` states the set it derived, one `LOOP-ROUTE:` line per section, above
  `LOOP-BLOCKING:` — the anchored form the worker's own block carries, so the run reads the two answers with one
  reader.
- `tools/loop/lib.sh` holds the reader (`loop_route_lines_file`, the anchored `^[[:space:]>*-]*LOOP-ROUTE:` the change
  directory reader already applies, over a file), the set (`loop_route_pairs`, both answers as `<doc> §<id>` sorted
  unique) and the comparison (`loop_route_divergence`, `""` or `worker §2 · reviewer §4`).
- `tools/loop/run.sh` takes the comparison once the round's answer is in hand, at the one place the answer is
  demonstrably complete (the branch that reads `blocking_count`), and hands it to the record.
- `tools/loop/state.sh` keeps it as `metrics.routeDivergence` (`--route-divergence`, null when empty) and prints it in
  the item's row of the per-item table, beside the verdict.

The comparison is a **fact for the reader and gates nothing**, the way `gateRepeat` and `repeatReads` gate nothing: a
divergence is a misroute to name, not a reason to refuse a change that passed its round. So no arm reads it, and a
divergent item still closes — the case asserts exactly that.

The two silences are kept apart from an agreement: a report that states no route, and a run that compared nothing,
both leave `metrics.routeDivergence` null, and a null prints nothing. `""` from `loop_route_divergence` means "not two
comparable answers" and never "they agreed", which is why the function returns empty for both and the record carries
`null` rather than `""`.

## Blast radius

- `tools/loop/lib.sh` — three functions, no existing one touched (`loop_route_lines`, `loop_route_ids` and
  `loop_route_resolves` keep their callers).
- `tools/loop/run.sh` — one variable, one call site at the review's answer, and the flag handed to the five
  `state.sh done` arms, so a rework round, a falsified item, a blocked item and both cut arms record the same fact.
- `tools/loop/state.sh` — one flag, one metric key, one row clause.
- `tools/loop/prompts/reviewer.md` — one paragraph in step 7, one line in the report block.
- `tools/loop/tests/cases/run-8.sh` and `tools/loop/tests/loop-case-index.sh` — one case, one declared row, one
  dispatch arm.

Nothing is derived from the figure: no bound, no verdict, no queue order. A run that records a divergence and one
that records none have the same outcome for the same change.

## Rollback

Revert the five files: the metric key is additive (a record written before it has no key, and the table prints the
dash it prints for every unreported figure), the reviewer's line is additive (a report that states none prints
nothing), and the case is the only reader of either.

## Alternatives the evidence eliminated

- **Derive the reviewer's set in the run instead of asking the reviewer for it.** The derivation is
  `bash tools/check-rule-routes.sh --diff <range>`, which the reviewer already runs on the diff it was handed; running
  it a second time in `run.sh` would derive the same set from a diff the run does not hold (`run.sh` holds the branch,
  not the round's pathspec), and a second derivation is a second answer, not a comparison.
- **Read the two reports in `report.sh` at report time instead of comparing at review time.** The record would then
  carry no `metrics.routeDivergence`, the item asks for the record, and the reports of a run are not all on disk for
  an adopted item (`run.json` carries the answer, the item directory may not).
- **Make a divergence block a round.** Rejected on the item's own words: it is a fact for the reader, and a misroute
  the reviewer named as a finding already blocks by being a finding.
