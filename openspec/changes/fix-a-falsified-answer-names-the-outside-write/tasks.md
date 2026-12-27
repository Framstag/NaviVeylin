# Tasks

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-8.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `run#aFalsifiedAnswerNamesTheOutsideWrite`: a child answers `falsified` over an item tree at the base and writes
      `$LOOP_CHILD_ROOT/notes/dropped.txt` by absolute path from outside the project; the record must still be
      `falsified`, and both the item note and the closure carry `notes/dropped.txt`.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#aFalsifiedAnswerNamesTheOutsideWrite'` fails on the
      base with `the premise does not hold: 'notes/dropped.txt' not found in: the premise does not hold` —
      `evidence/red-on-HEAD-992.log`, `evidence/red-on-HEAD-992.xml` (2026-12-20T04:11:57Z).

## 2. The reading reaches the falsified note and closure

- [x] 2.1 `tools/loop/run.sh` — read `falsified_write_clause="$(item_outside_write_clause)"` in the `falsified` arm
      and append it to `falsified_evidence` and to the item's `--note`.
      Verify: `run#aFalsifiedAnswerNamesTheOutsideWrite` passes, and the four cases that share the arm pass unchanged.

## 3. The case, the half that keeps its record, and the mutation

- [x] 3.1 `tools/loop/tests/cases/run-8.sh` — the new case asserts the verdict stays `falsified`, the note names
      `notes/dropped.txt`, and the closure log names it too. `tools/loop/tests/loop-case-index.sh` — add the dispatch
      row.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#*alsif*'` — 5 of 5 pass
      (`evidence/focused-cases-992.log`, `evidence/focused-cases-992.xml`).
- [x] 3.2 `tools/loop/tests/loop-mutations.sh` — record `992.1` replaces
      `falsified_write_clause="$(item_outside_write_clause)"` with `falsified_write_clause=""`, so the case must fail
      when the reading is dropped.
      Verify: `bash tools/loop/tests/loop-mutations.sh --only 992.1` — red, restore, green
      (`evidence/mutation-992.1.log`).
- [x] 3.3 `tools/loop/tests/cases/run-1.sh` — `run#falsifiedSkipClosesWithItsMeasurement` asserts the falsification
      with no reading writes no clause about the caller's tree in its closure or note.
      Verify: the case passes in the focused selection (`evidence/focused-cases-992.log`).

## 4. Bounds, guideline and structural checks

- [x] 4.1 `tools/loop/layout.tsv` — raise the bounds for `run.sh`, `tests/cases/run-1.sh`,
      `tests/cases/run-8.sh` and `tests/loop-case-index.sh` to the files' new line counts.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#everyCaseDeclaresTheFilesItCanReach'` passes.
- [x] 4.2 `guidelines/Backlog.md` section 5 — record the falsified closure's clause beside the empty-tree clause.
      Verify: `tools/check-doc-routes.sh` and `tools/check-rule-routes.sh` pass.
- [x] 4.3 `openspec/changes/fix-a-falsified-answer-names-the-outside-write` — archive the delta into
      `openspec/specs/agent-issue-loop/spec.md` with `openspec archive --yes`, carrying this evidence directory.
