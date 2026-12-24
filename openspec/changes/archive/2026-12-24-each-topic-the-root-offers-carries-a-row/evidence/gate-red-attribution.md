# Gate red attribution — the waived clause (tail, phase F)

The gate was run once by the gate child; it is never re-run here. Its line, quoted from the first
process (full log: `gate.log` beside this file; every step XML copied into this directory and into
`/home/tim/projects/NaviVeylin/.pi/issue-loop/items/1331`):

```
LOOP-GATE: tests=67 failures=0 errors=1 (bash tools/gen-feature-list.sh --check-classification 15s, tools/check-doc-values.sh 1s, tools/tests/check-doc-values-selftest.sh 1s, tools/check-doc-routes.sh 4s, tools/tests/check-doc-routes-selftest.sh 34s, tools/mutate.sh --mutations tools/tests/check-doc-routes-mutations.json --list 1s, tools/check-rule-routes.sh 17s, tools/tests/check-rule-routes-selftest.sh 23s, tools/mutate.sh --mutations tools/tests/check-rule-routes-mutations.json --list 0s, tools/check-todo-references.sh 5s, tools/check-openspec-hygiene.sh 3s, tools/tests/check-openspec-hygiene-selftest.sh 2s) — failing: tools/check-openspec-hygiene.sh
```

## The failing output (read from `gate.log`, not re-run)

`gate.log:142` — the step's one and only `::error`, the whole of `errors=1`:

```
::error file=openspec/changes/a-device-probe-lets-the-run-work-device-items/.openspec.yaml::no 'x-issue:' field and no 'fix-issue-<N>-' name — nothing in the tree says which item this change answers, so a second change for that item is caught only by the archive that makes this one unarchivable; write 'x-issue: <number>', or 'x-issue: none' when no item is owed
```

For context, `gate.log:143` is not the error: five changes created before the field's requirement
date (2026-11-19) are *reported rather than refused*
(`a-case-name-resolves-to-one-harness=2026-11-14, run-event-stream-is-typed=2026-11-14,
settings-taxonomy-and-surface=2026-11-14, the-bounds-spend-and-budget-are-typed=2026-11-14,
the-print-sites-are-converted=2026-11-14`). `gate.log:147` records
`LOOP-GATE-BASERED-UNMEASURED:tools/check-openspec-hygiene.sh — no clean tree at e4f1c5bffe34 to
measure it in, so its red stays with the item`.

## Why this red is not this change's own paths

- **Another change's open delta.** The failing file is
  `openspec/changes/a-device-probe-lets-the-run-work-device-items/.openspec.yaml` — the live change
  about the engine's device probe (its proposal: "surface: 1 engine branch over 1 file, 1 profile
  key, 1 probe script, 1 prompt paragraph…"). The change `each-topic-the-root-offers-carries-a-row`
  edits the Settings registry and topic files, the translations, the guard tests and
  `specs/settings-taxonomy` / `specs/settings-surface` (its `tasks.md`, tasks 1.1–1.10) plus its own
  change directory. It never writes that path.
- **Red before this work.** The `a-device-probe-lets-the-run-work-device-items/` directory was
  created 2026-12-24 18:20 — about three hours before this run's first event
  (`events.jsonl` session timestamp `2026-12-24T20:10:10.511Z`; `work-package.md` written 21:10
  local, before the run's diagnosis, apply and archive at 21:17). The work package written at
  filing already records the condition: hygiene "cannot read an `x-issue:` and reports it among the
  live changes missing one" — the missing field was a known live-change state before this item did
  anything. The gate child itself named it an "unrelated live change" in its closing answer
  (`worker-tail-report-gate-output.txt:204`).
- **Red after this work.** At tail time, `ls -la` of that directory lists only `design.md`,
  `proposal.md`, `specs/`, `tasks.md` — still no `.openspec.yaml`. The tail wrote nothing outside
  this `evidence/` directory, so the tree the gate measured is the tree that stands, and a re-run
  (which is not done here) would fail that step identically.
- **The step itself is healthy.** `tools/tests/check-openspec-hygiene-selftest.sh` passed all 14
  cases inside the same gate (`gate.log:148-150`); the error is another change's missing field, not
  a defect in the check and not a case this change answers for.

Waived in the tail report as `LOOP-GATE-WAIVED`, naming the suite as
`LOOP-GATE-WAIVED-SUITE: tools/check-openspec-hygiene.sh`.
