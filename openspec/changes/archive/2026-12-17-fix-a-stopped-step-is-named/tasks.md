# Tasks — a stopped step is named while it is stopped

Reference: `proposal.md` for the evidence, `design.md` for the single fix and the alternatives the tree eliminated,
`guidelines/Backlog.recipes.md` (section 7b, the bound's paragraph) for the section that gains the paragraph, and
`openspec/specs/agent-issue-loop/spec.md` for the requirement the delta adds.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/gate.sh` — the case `gate#aStoppedStepIsNamedBeforeItsBound`: a throwaway
      repository (`new_project`) whose one suite prints a line and then stops itself (`kill -STOP "$$"`), a profile
      copied from `loop.conf` with `LOOP_GATE_STEP_MAX_SECONDS=10`, `LOOP_GATE_SUITES="notes/*|bash <d>/suite.sh"` and
      its own tally directory; the gate is started with `--base` inside a bounded wait, and the case asserts the
      console carries **one** line matching `— the step is stopped, not running (state T); the bound at 10s is the only
      thing that will end it`, that the gate exits `1`, and that the bound still prints
      `the step overran its bound of 10s and was ended`.
      Verify: with the poll unchanged, `bash tools/loop/tests/loop-selftest.sh --case
      'gate#aStoppedStepIsNamedBeforeItsBound'` fails — the count is `0` where the line requires `1`, and the step is
      only named at its bound — `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`.
- [x] 1.2 `tools/loop/tests/cases/gate.sh` (its `loop_shell_cases` set) and `tools/loop/tests/loop-case-index.sh` (the
      dispatcher's arm table) — one row and one arm for the case, so it is a case of the suite and not a body nobody
      runs.
      Verify: `bash tools/loop/tests/loop-selftest.sh --list` names it, and the arm table's own case
      (`driver#anArmTableInASecondFileIsCompared`) passes.

## 2. The arm, and the record that proves it can fail

- [x] 2.1 `tools/loop/gate.sh` — `proc_group_stopped <pgid>`: `stopped` is `T` when a member of that process group is in
      state `T`, read from the third field of `/proc/<pid>/stat` with the shell's own `read` (no fork), the fields being
      taken after the last `) ` of the line; empty when no member is stopped.
      Verify: `bash -n tools/loop/gate.sh`, and `gate#aStepIsBoundedAndTheOverrunNamesIt` still passes.
- [x] 2.2 `tools/loop/gate.sh` — one arm in `wave_wait()`, after the bound's arm and before `done_all=0`: when the
      slot's group holds a `T` and the slot has not been named yet, print the one line and remember it
      (`st_named_stopped`), the scan running at most once a second per slot (`st_state_at`), leaving the bound to end
      the step.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'gate#aStoppedStepIsNamedBeforeItsBound'` passes —
      `evidence/after-change.xml`, `evidence/after-change.log`.
- [x] 2.3 `tools/loop/tests/loop-mutations.sh` — the record `948.1`, which empties the state the arm reads, so the case
      that names the line must notice.
      Verify: `bash tools/mutate.sh --mutations tools/loop/tests/loop-mutations.sh --files tools/loop/gate.sh` runs the
      record red and restores the file — `evidence/mutation-948-1.log`.
      `evidence/mutation-948-1.log`.

## 3. The bounds the growth moves

- [x] 3.1 `tools/loop/layout.tsv` — `gate.sh`, `tests/cases/gate.sh` and `tests/loop-case-index.sh` raised to the
      lengths they now have, each with its reason in the same row's note, and `proc_group_stopped` added to `gate.sh`'s
      `owns` cell.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#noEngineFileExceedsItsBound'` and
      `--case 'driver#anOwnedFunctionIsInItsOwnersFile'` both pass.

## 4. The record in the guideline

- [x] 4.1 `guidelines/Backlog.recipes.md` section 7b — one paragraph after the bound's own: the three arms the poll
      carried, the 2026-11-16 incident (state `T` at 13:03:30Z, thirty silent minutes, `overrun` at 13:33:31Z and the
      `rc=124` red it left in `run.baseRed`), the arm's group scan and its line, and that the bound stays the only
      authority over a step's clock.
      Verify: `bash tools/check-doc-routes.sh`, `bash tools/check-doc-values.sh`, and the section read back.

## 5. The delta, the checks, and the gate

- [x] 5.1 `openspec/changes/fix-a-stopped-step-is-named/specs/agent-issue-loop/spec.md` — the one ADDED requirement and
      its one scenario, whose `**Case**` is the case 1.1 wrote.
      Verify: `bash tools/check-openspec-hygiene.sh` and `bash tools/loop/evidence-check.sh
      openspec/changes/fix-a-stopped-step-is-named --root .` report `PASS`.
- [x] 5.2 `bash tools/check-change-readiness.sh` over the change, and the change archived with the delta it merges
      (`openspec archive --yes`), the archive being the completion this change owes before its gate.
      Verify: the change directory is under `openspec/changes/archive/` with a date prefix, and the main spec carries
      the requirement.
- [ ] 5.3 The project's gate, once, from the change root: `./tools/loop/gate.sh`.
      Verify: a `LOOP-GATE:` line with `failures=0 errors=0`, quoted in the item's report — `evidence/gate.log`.
