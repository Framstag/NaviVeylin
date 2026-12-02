# Design — the report says which of its closures the run adopted

## Root cause

One mechanism: every reader of a closure counted `result == "done"` and printed that word, so the fact the state
records beside it (`adopted: true`, written by `done --adopted yes`) had no reader at all. The three count sites
(`tools/loop/state.sh:357`, `tools/loop/state.sh:1653`, `tools/loop/report.sh:147`) and the row template
(`tools/loop/state.sh:1722`) each re-derived the closures from the result alone.

## The fix, and why this one

Two levers were available and only one was taken:

- **Read the recorded field.** `adopted` is a fact the writer sets, so a reader that reads it cannot be wrong about
  the closure it describes. Taken.
- **Derive the adoption from the spend.** A closure whose `metrics.tokens` is null and whose `merged.branch` is not
  would look like an adoption — and would also match an authored closure under a provider that streams no usage,
  which is exactly the shape `report#zeroUsagePrintsDashNotZero` exists to keep honest. Eliminated: it makes the dash
  mean *nothing was spent* where the report's own rule says *not measured*.

The count is derived once, in `tools/loop/report.sh:152`, and printed from that variable at the three endings; the two
`state.sh` sites count it in the jq filter that already builds their line. The phrase is appended after `cut N` so
that the five existing cases asserting the line's prefix keep reading what they read.

## Blast radius

- Five print sites and one derivation; no behaviour of a child, a gate or a landing is touched.
- `tools/loop/report.sh` grows 5 lines (1 331 → 1 336), under its bound of 1 664; `tools/loop/state.sh` grows 15
  (1 806 → 1 817), under its bound of 2 258; `tools/loop/tests/cases/report.sh` grows 41 (2 307), under its bound of
  2 753. No bound moves.
- The crosscheck block (`record_crosscheck`) and everything the record's own reading prints are untouched.

## Rollback

Revert the diff: the row and the three endings read `\(.result)` and `closed N` again, and a state carrying the field
prints as it did before the change — no state file is rewritten by any of it, so there is nothing to migrate back.

## The red case, and what it does not cover

`report#anAdoptedClosureSaysSo` reads each of the three readers and the row, and it takes the yield line whole with
`grep -m1 '^closed '` rather than matching the phrase anywhere in the report: the report prints the record's own
crosscheck of the same numbers later, and a substring assertion satisfied by that line leaves the yield line free to
lose its split unnoticed — which is what mutation 1065.1 first proved (`GREEN`, the case did not notice). The two
`state.sh` readers and the row are asserted separately, so each of the three records has a case line that fails
without it.

Not covered: the `--from-events` crosscheck's own figures, which are the record's and are the same as they were.
