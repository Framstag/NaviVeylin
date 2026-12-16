# Design

## Context

The gate subtracts from an item's tally the reds the run's base already carried (#944). The record is a map from a
step's command to the failing case names it produced (`run.baseRed`, written by `tools/loop/state.sh base-red-step`,
read by `tools/loop/gate.sh`). A step that fails **without naming a case** offers no name to pair, so the step-level arm
of the subtraction reads the count: `now_count -eq 0` with an empty base record subtracts the step whole.

Constraints: the record is JSON in the run's state file, so a new key is additive and a reader that does not know it
must fail safe; the gate is single-threaded shell, no dispatcher or thread is involved; the case that proves the fix
must drive the gate through its own pre-flight, because the subtraction has no other seam.

## Goals / Non-Goals

Goals: an unnamed red the base did not carry stays with the item; a record written before the change is never read as
one with lines; the refusal is named so a reader sees what was not waived.

Non-goals: the gate's selection cost (#1399, #1398), the treatment of a step that exists only in the item's tree
(#943), and any change to how a *named* case is paired.

## Decisions

### D1 — The pair is the first non-empty line of the step's own output

| option | what it costs | why rejected |
|---|---|---|
| A. Pair on the whole output's digest | a digest of a 40-minute log, and any timestamp inside it moves | the gate's own output carries elapsed seconds, so a digest differs on every run and would refuse every subtraction |
| B. Pair on the failing step's exit code and duration | nothing to compute | the code is 1 for every red, and the duration moves — it cannot tell two reds apart |
| C. Pair on the first non-empty line | one `awk` over the log the gate already holds | — chosen |

The first error line is what a check prints instead of a case name — `tools/check-openspec-hygiene.sh` names the file
and the reason there — so the pair a reader takes by eye is the pair the gate takes by code.

### D2 — The line travels beside the case names, in one record and through one loader

Alternatives: a second state key read at each site that subtracts (two reads that can disagree, and the pre-flight
writes both); a separate record file beside the state (a second home for one measurement); one loader — `base_red_load`
— that fills both, called at both sites. Chosen: one loader, because a record read at one site and a line at another
is exactly the mismatch the change exists to end, and the cache read has the same shape (`cases` and `lines` kept
apart, so a cache written before this change is not read as one with lines).

### D3 — A missing line keeps the red

The record a run wrote before this change has no `baseRedLine`. Reading that as "the lines match" would subtract the
item's red — the defect — and reading it as "the lines differ" keeps the red, which is the safe direction: it costs a
red the base really did carry, once, and never waives a new one. The alternative — backfilling at read time from the
base-red log the gate keeps — was rejected: the log is not part of the record, and a reader that reconstructs a
measurement is a second measurement.

## Open decisions

none

## Risks / Trade-offs

- [A step red on the base, then red again for the same reason, prints a slightly different line] → the red stays with
  the item once, visibly, as `LOOP-GATE-BASERED-UNNAMED:<step>`; a person who sees it knows the record needs no repair,
  because the next run measures it again.
- [A check prints an unstable first line, e.g. a path in a temp directory] → its reds stop being subtracted, and every
  such item carries them. Accepted: the alternative is subtracting reds nobody can tell apart, which is the defect.
- [The record grows one map per run] → a step name and one line; the state file is rewritten per gate, and the keys are
  bounded by the profile's step set.

## Migration Plan

No migration. A run state written before this change reads as a record with no lines, so its unnamed reds are charged
to their items until the next gate measures the step again. A revert drops the key and the arm.

## Verification

- `bash tools/loop/tests/loop-selftest.sh --case gate#aStepsUnnamedRedIsPairedByItsLine` — red on HEAD, green with the
  fix (logs in `.pi/issue-loop/items/1391/`).
- The driver cases the delta moves: `driver#noEngineFileExceedsItsBound` and `driver#anOwnedFunctionIsInItsOwnersFile`.
- Revert-check, mutation `1391.1`: the line comparison turned into `if true`, which must redden the same case; restore,
  re-run green.
- The whole suite once, by hand: the gate cannot afford its own selection on this tree (689 of 689 cases, ended at
  3 000 s), which is why the landing is a hand pass and the numbers here stand where a verdict would.
- `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh` and `tools/check-openspec-hygiene.sh` stay green.
