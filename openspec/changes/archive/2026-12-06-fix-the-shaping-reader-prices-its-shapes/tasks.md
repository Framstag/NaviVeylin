# Tasks

## 1. The red cases

- [x] 1.1 Add `case_shaping_theConsumerEnumeratesItsShapes`, `case_shaping_everyShapeCarriesAScore` and
  `case_shaping_theDuplicateRowIsTheTrackersAnswer` to `tools/issues/tests/issue-tooling-cases.sh`, beside the three
  existing consumer cases, with one helper (`shaping_options_block`) that slices the marked table. Register
  `shaping#theConsumerEnumeratesItsShapes`, `shaping#everyShapeCarriesAScore` and
  `shaping#theDuplicateRowIsTheTrackersAnswer` in `ISSUES_SHELL_CASES` and in `issues_run_shell_case`.
  Verify: `bash tools/issues/tests/issue-tooling-selftest.sh --list` names all three.
- [x] 1.2 Run all three on the base tree, before the skill is touched, and record them red —
  `bash tools/issues/tests/issue-tooling-selftest.sh --case 'shaping#theConsumerEnumeratesItsShapes'`, and the same
  for the other two. Verify: each exits 1 with `FAIL shaping#…`; the first fails on
  `'<!-- shape-options -->' not found in:`. Logs: `evidence/red-on-base-commit.log`, tally
  `evidence/red-on-base-commit.xml` (`tests="3" failures="3"`).

## 2. The reader enumerates and prices

- [x] 2.1 `.pi/skills/reshape-issue/SKILL.md` §2 — replace the two-forms paragraph with the enumeration obligation:
  at least two distinct mechanisms plus a `leave it` row, in the marked table whose columns are the rubric's own.
  Verify: `case_shaping_theConsumerEnumeratesItsShapes` exits 0.
- [x] 2.2 The same §2 — the rubric and its marked score block (`<!-- shape-scores -->`), one integer 0–10 per row
  with the outcome and the anchor, the leave-it row scored on the same scale, and the deltas read as
  `answer-decision` reads them. Verify: `case_shaping_everyShapeCarriesAScore` exits 0.
- [x] 2.3 The same §2 — the duplicate column is `tools/issues/duplicates.sh --dry-run --json` (fingerprint) and the
  `nvid` markers, with `create.sh`'s `exit 4` named as the filing-time backstop. Verify:
  `case_shaping_theDuplicateRowIsTheTrackersAnswer` exits 0.

## 3. The rule's own two copies

- [x] 3.1 `guidelines/Backlog.md` §5 — the shaping-inbox paragraph states the set the reader owes, its rubric and its
  duplicate check, so the sentence that says "the one mechanism" no longer contradicts the skill.
  Verify: `./tools/look.sh 'the one mechanism the item' --path guidelines/Backlog.md` → no match, and
  `./tools/check-doc-routes.sh` passes.
- [x] 3.2 `openspec/specs/shaping-inbox/spec.md` — the delta in this change merges on archive.
  Verify: `openspec archive --yes` exits 0 and the requirement carries six scenarios.

## 4. The suite and the gate

- [x] 4.1 Run the whole issue tooling suite: `bash tools/issues/tests/issue-tooling-selftest.sh`.
  Verify: exit 0, no `FAIL` line. Copy the log to `evidence/green-suite.log`.
- [x] 4.2 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-shaping-reader-prices-its-shapes --root .`
  from the change root. Verify: every check passes (C6 resolves `guidelines/Backlog.md §5`).
- [x] 4.3 The gate, once: `./tools/loop/gate.sh`, started detached and polled.
  Verify: the log ends with a `LOOP-GATE:` line.
