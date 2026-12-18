# Tasks — the item boundary re-runs the pre-screen and replaces the queue

Reference: `proposal.md` for the evidence, `design.md` for the single fix and the alternatives the tree eliminated,
`guidelines/Backlog.md` section 7 for the section that gains the paragraph, and
`openspec/specs/agent-issue-loop/spec.md` for the requirement the delta adds.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-9.sh` (its `loop_shell_cases` set) and `tools/loop/tests/loop-case-index.sh`
      (the dispatcher's arm table) — the case `run#anItemAnsweredMidRunIsWorkedByTheSameRun`: a two-item budget over
      scenario two with #21 and #24 eligible at the start and #22 held as a decision; #21's worker answers #22's
      decision and the case requires two worker prompts and the items `21 22`.
      Verify: on the base the case fails with `expected '21 22', got '21 24'` — `evidence/red-on-HEAD.log`,
      `evidence/red-on-HEAD.xml`; with the fix it passes — `evidence/after-change.log`,
      `evidence/after-change.xml`.

## 2. The boundary reading and its cost

- [x] 2.1 `tools/loop/run.sh` — the item loop calls the pre-screen at every item boundary through
      `prescreen-arm.sh`'s `pre_screen` (`tools/loop/run.sh:2406`), after the item is recorded and before the next
      tick; the one-shot empty-queue pass and `queue_passes` are removed; `state.sh queue` replaces `.queue` with the
      new reading and drops the recorded item; the deadline/bound-cut guard is kept and the reading is skipped when
      the remaining time is below the recorded per-boundary cost.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#anItemAnsweredMidRunIsWorkedByTheSameRun'`,
      `run#everyPhaseBoundaryIsPrinted`, `run#prescreenAnnouncesItselfBeforeItReturns`,
      `run#aFailedPreScreenRecordsItsStopReason`, `run#emptyQueueIsNotAFailure` and
      `run#childIsEndedAtTheRunsDeadline` pass.
- [x] 2.2 `tools/loop/loop.conf` — `LOOP_PRESCREEN_BOUNDARY_SECONDS=105` beside `LOOP_ITEM_FLOOR_MINUTES`, recording
      the measured 1m45s per-boundary pre-screen cost (1.5 % of the 65-minute item floor).
      Verify: `bash -n tools/loop/run.sh`, `bash tools/check-doc-values.sh` and the run reads the key at
      `tools/loop/run.sh:2400`.

## 3. The bounds and the proof it can fail

- [x] 3.1 `tools/loop/tests/loop-mutations.sh` — record `1471.1`, which skips the boundary pre-screen; the guard case
      must fail with `expected '21 22', got '21 24'`, restore and go green again.
      Verify: `bash tools/loop/tests/loop-mutations.sh --only 1471.1` — `evidence/mutation-1471-1.log`.
- [x] 3.2 `tools/loop/layout.tsv` — `run.sh` restated to 2 414 lines, `tests/cases/run-9.sh` raised to 457 and
      `tests/loop-case-index.sh` to 823, each with its reason in the row's note.
      Verify: `driver#noEngineFileExceedsItsBound`, `driver#theSharedNamesAreDeclared` and
      `driver#anOwnedFunctionIsInItsOwnersFile` pass.

## 4. The record in the guideline

- [x] 4.1 `guidelines/Backlog.md` section 7 — one paragraph: the item boundary re-runs the pre-screen and replaces the queue,
      the item just finished is dropped by the queue writer, a boundary keeps its queue when the reading cannot be
      taken, and the measured 1m45s (105 s) cost is recorded beside `LOOP_ITEM_FLOOR_MINUTES`.
      Verify: `bash tools/check-doc-routes.sh` and `bash tools/check-doc-values.sh` pass.

## 5. The delta, the checks, and the gate

- [x] 5.1 `openspec/changes/the-item-boundary-re-runs-the-pre-screen/specs/agent-issue-loop/spec.md` — one ADDED
      requirement with its one scenario, whose `**Case**` is the guard case from 1.1.
      Verify: `bash tools/check-openspec-hygiene.sh`, `bash tools/loop/evidence-check.sh
      openspec/changes/the-item-boundary-re-runs-the-pre-screen --root .` and
      `bash tools/check-change-readiness.sh openspec/changes/the-item-boundary-re-runs-the-pre-screen` report PASS.
- [x] 5.2 The change's delta classified (`agent-issue-loop` is already in `tools/feature-list/specs.json`), and the
      change archived with the delta it merges (`openspec archive --yes`).
      Verify: the change directory stands under `openspec/changes/archive/` with a date prefix, and
      `openspec/specs/agent-issue-loop/spec.md` carries the requirement.
- [ ] 5.3 The project's gate, once, from the change root: `./tools/loop/gate.sh`.
      Verify: a `LOOP-GATE:` line with `failures=0 errors=0`, quoted in the item's report — `evidence/gate.log`.
