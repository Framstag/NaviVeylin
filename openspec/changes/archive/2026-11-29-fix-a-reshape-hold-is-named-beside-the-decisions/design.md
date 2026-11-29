# Design — one line beside the decisions, and the label that earns it

## Root cause

`tools/loop/report.sh` prints `decisions the owner owes:` from two predicates and nothing else: an item's recorded
decision label (`.items[].escalatedLabel`) and an exclusion whose verdict is the profile's decision value
(`.excluded[].verdict`). A hold writes neither — `tools/loop/labels.sh` deliberately writes no decision label beside a
hold, because a hold states no question — so a round that ended an item at the context ceiling leaves its request in
`agent/needs-shaping` and in one tracker comment, and the report a person reads says nothing about it. Measured
2026-11-24 over `.pi/issue-loop/runs/2026-11-24T19:16:19Z.json`: #1064 and #1021 held, line read
`decisions the owner owes: #908 · #905 · #903`.

## The single fix

Two print-side pieces and no new state:

1. `tools/loop/report.sh` prints `reshape requests: <#n · #m|none>` immediately after the decisions line. Its
   predicate is the union of the two places a hold stands in the run's own record — an item whose result is `skipped`,
   whose verdict is one of the profile's `shapingVerdicts` and which carries no decision label; and an exclusion whose
   verdict is the profile's `heldVerdict` and whose evidence names the profile's `shapingAgent`. Both are read from the
   state file the report already opens, so no tracker read is added.
2. `tools/loop/prescreen.sh` appends the shaping label to a held item's evidence, and only when the tracker carries it.
   Without that write the second half of the predicate cannot exist: the exclusion records `status/on-hold` for a
   reshape request and for a person's own park alike, and the report may not ask the tracker which is which.

The line's title names no profile value. `held` is `roles.heldVerdict` in `tools/tooling.json`, and
`tools/check-portability.sh` reads a profile value inside a quoted `printf` format as a leak — the engine must not spell
the project's vocabulary. `reshape requests` is English prose about the request, so the line says that.

LOOP-ROUTE: guidelines/Backlog.recipes.md §7e

## Why not the alternatives

Each was eliminated by the owner's recorded answers on issue #1067 (decision D of 2026-11-26, then decision C of
2026-11-26), not by preference:

- **Cut the round instead of holding it, and refund the attempt** (the issue's fix (a)): its discriminator is dead. The
  kept patches of both rounds the issue is filed about hold 256 and 257 changed files, so "the round left work to
  continue" is true in both and the verdict would not have moved for either; "produced nothing" is really "committed
  nothing", which is true of every child the run ends at a bound. It also reverses a landed clause and cannot refund
  anything, because the attempt charge lives in machine-local code the repository does not carry.
- **Name the holds on the decisions line**: that line would then disagree with the count printed one block above it,
  and the cap it describes — and a hold would read as a question, which is the reading the shipped requirement exists
  to forbid.
- **Print the label from the profile** (`printf '%s for reshaping: …' "$(loop_role heldVerdict)"`): green, but a
  display sentence's grammar would then depend on a profile value another project may set to a noun, and it adds a
  config read for a string no logic reads.
- **A second documented exception in `tools/check-portability.sh`**, or a `portabilityExceptions` list in the profile:
  green, and both are holes in a guard whose worth is that its values are read from the profile rather than waived.

## Blast radius

`tools/loop/report.sh` (one print), `tools/loop/prescreen.sh` (one profile read and one evidence append),
`tools/loop/layout.tsv` (two bounds), the two suite cases, one spec requirement with two scenarios, and one guideline
paragraph. No app module, no native boundary, no Gradle input.

## Verification

- `bash tools/loop/tests/loop-selftest.sh --case report#aReshapeHoldIsNamedBesideTheDecisions` — red on HEAD
  (`evidence/red-on-head.log`, `expected '#21 · #22', got ''`), green on the change (`evidence/green-on-change.log`).
- `bash tools/loop/tests/loop-selftest.sh --case prescreen#aHoldForReshapingNamesItsShapingLabel` — red on HEAD
  (`'agent/needs-shaping' not found in: status/on-hold`), green on the change.
- `bash tools/check-portability.sh` — red on the first wording of the line (`tools/loop/report.sh` named the project
  value `held`), green on this one: `OK — 67 engines and 9 templates name no project value`.
- `bash tools/loop/tests/loop-selftest.sh --case driver#noEngineFileExceedsItsBound` — green after the two bound rows.
- The gate over the engines: `tools/loop/tests/loop-selftest.sh --from-git <base>` and the shell checks
  (`evidence/gate.log`).

## What this change does not do

It does not refund the attempt a round that committed nothing spent, and it does not change what `too-wide` says about
the remedy; both are the issue's own stated residue and a person's to take. It writes no tracker label.
