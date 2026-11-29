# A reshape request is named beside the decisions

## Why

A round the run's own context ceiling ends writes `status/on-hold` with `agent/needs-shaping` — the loop's own ask
that a person reshape the item — and merges nothing. The item then stands nowhere a person reads: `tools/loop/report.sh`
builds its `decisions the owner owes:` line from the decision label an escalation writes, and a hold writes no such
label by design (requirement "A hold is not a decision", `openspec/specs/agent-issue-loop/spec.md`).

Measured 2026-11-24 (run state `.pi/issue-loop/runs/2026-11-24T19:16:19Z.json`, issue #1067): #1064 and #1021 were
both held at the context checkpoint — 91 140 and 90 092 tokens — and the run's owner-facing line read
`decisions the owner owes: #908 · #905 · #903`, which names neither of them. #1021 was on its sixth attempt.

**Root cause, and its evidence.** `tools/loop/report.sh` prints that one line and reads only two things: the decision
label a recorded item carries (`.items[].escalatedLabel`) and an exclusion whose verdict is the profile's decision
value (`.excluded[].verdict`). Nothing in the report reads a shaping verdict or a hold's shaping label, so a hold the
loop itself wrote survives only on the tracker, in a label and a comment no report repeats. The defect contradicts the
shipped sentence that a bare hold SHALL be reported as a hold — it is reported, but only as a tracker label.

Red on HEAD, before the fix (`evidence/red-on-head.log`):
`report#aReshapeHoldIsNamedBesideTheDecisions` fails `expected '#21 · #22', got ''`, and
`prescreen#aHoldForReshapingNamesItsShapingLabel` fails `'agent/needs-shaping' not found in: status/on-hold`.

The single fix: the report prints a second line, `reshape requests:`, beside the decisions, naming the run's own items
a shaping verdict held with no decision label and the exclusions a pre-screen recorded as held whose evidence names the
profile's shaping agent; the pre-screen records that label in the held item's evidence, because the report reads the
run's state and never the tracker.

## What changes

Additive, not breaking: the decisions line, every verdict, every count and every label the run writes stay exactly as
they are, and no tracker write is added. Two engine files, the layout bounds their growth moves, two suite cases, one
spec requirement with two scenarios, and one guideline paragraph.

## Impact

- `tools/loop/report.sh` — one `printf 'reshape requests: …'` beside the decisions line, reading `.items[]` and
  `.excluded[]` of the run's state.
- `tools/loop/prescreen.sh` — the shaping label is read from the profile and appended to a held item's evidence, and
  only when the tracker carries it.
- `tools/loop/layout.tsv` — the two bounds this growth moves, each with its reason.
- `tools/loop/tests/loop-case-index.sh` and `tools/loop/tests/loop-cases.sh` — the two cases the delta's scenarios name.
- `openspec/specs/agent-issue-loop/spec.md` — one ADDED requirement, "A reshape request is named beside the decisions".
- `guidelines/Backlog.recipes.md` — a paragraph under "Leftovers, the report and the queue", which already describes
  the hold's owner-facing reading.

Rollback: revert the commit. The line is additive and no reader depends on it; a report without it prints what it
printed before.

## Scope

The tooling only: the loop's report and pre-screen. No app module, no native boundary, no phone or car surface, so no
on-device verification is owed and the gate is `tools/loop/tests/loop-selftest.sh` plus the shell checks that read the
engine (`tools/check-portability.sh`, `tools/check-doc-routes.sh`, `tools/check-openspec-hygiene.sh`).
