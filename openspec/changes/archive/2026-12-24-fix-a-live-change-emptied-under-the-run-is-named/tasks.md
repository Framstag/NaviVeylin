# Tasks — a live change that lost its files is named by the pre-screen arm

Reference: `proposal.md`, `design.md`, `guidelines/Backlog.recipes.md` section 7d.

## 1. The red case

- [x] 1.1 `tools/loop/tests/cases/run-9.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `run#aChangeEmptiedUnderTheRunIsNamed`: an emptied live change makes the run exit 5 with
      `change-empty=openspec/changes/<name>` and a stop reason naming exit 5 and starts no agent; the control
      change holding a file is not refused.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#aChangeEmptiedUnderTheRunIsNamed'` red on
      base (`tests="1" failures="1"`, `evidence/red-on-HEAD.xml`).

## 2. The fix

- [x] 2.1 `tools/loop/prescreen-arm.sh` — walk the change family in `pre_screen` and refuse with
      `change-empty=<path>` and `LOOP_REFUSE`.
- [x] 2.2 `tools/loop/events.tsv` — declare the `change-empty` event kind.
- [x] 2.3 `tools/loop/layout.tsv` — raise the three bounds with the reason.
- [x] 2.4 `tools/loop/tests/loop-mutations.sh` — add record `1530.1`.
- [x] 2.5 `guidelines/Backlog.recipes.md` section 7d — state the rule and its guard.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#aChangeEmptiedUnderTheRunIsNamed'` green,
      and `bash tools/loop/tests/loop-mutations.sh --files tools/loop/prescreen-arm.sh` red then green.

## 3. Documents and evidence

- [x] 3.1 `openspec validate fix-a-live-change-emptied-under-the-run-is-named --strict` passes.
- [x] 3.2 `bash tools/loop/evidence-check.sh openspec/changes/fix-a-live-change-emptied-under-the-run-is-named --root .` passes.
