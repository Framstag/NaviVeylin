# Tasks — a staged index is named at the start

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7d for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-10.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `run#aStagedIndexThatDisagreesWithHEADIsNamedAtTheStart`: a fixture tree with one staged deletion stops the
      start by name with the count and the path, four staged deletions print the total count and only the first
      three paths, and a clean tree still starts.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#aStagedIndexThatDisagreesWithHEADIsNamedAtTheStart'`
      fails on the base with `the refusal names the staged index: 'index disagrees with HEAD' not found` —
      `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`, `2026-12-29T10:06:36Z`).

## 2. The start guard and its vocabulary row

- [x] 2.1 `tools/loop/events.tsv` — add the `refuse-tree-with-staged-changes` row with `count:num` and `paths:text`
      and a format printing both.
- [x] 2.2 `tools/loop/run.sh` — after the branch guard, read the index against `HEAD`; when staged paths exist,
      emit `refuse-tree-with-staged-changes` with the count and at most the first three paths, record the stop
      reason and exit `LOOP_REFUSE` before the pre-screen.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#aStagedIndexThatDisagreesWithHEADIsNamedAtTheStart'`
      and `run#aCheckoutOffTheBaseBranchIsRefusedBeforeThePreScreen` and
      `run#aDirtyProjectTreeIsKeptAsAPatchAndTheRunGoesOn` pass — `evidence/after-change.log`,
      `evidence/after-change.xml` (`XML tests=3 failures=0`).
- [x] 2.3 `tools/loop/layout.tsv` — raise the `run.sh` bound for the guard and state the reason beside the number.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#noEngineFileExceedsItsBound'`.

## 3. The mutation, the guideline and the delta

- [x] 3.1 `tools/loop/tests/loop-mutations.sh` — add one mutation record that disables the new staged-index guard and
      names this case.
      Verify: `bash tools/loop/tests/loop-mutations.sh --check` and the record's own mutation run.
- [x] 3.2 `guidelines/Backlog.recipes.md` section 7d — state the staged-index refusal, its event and what it
      prints.
      Verify: `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`.

## 4. Completion before the gate

- [x] 4.1 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-a-staged-index-is-named-at-the-start --root .`
      from the change root and repair its findings.
- [x] 4.2 Archive the change with `openspec archive --yes` and run `./tools/loop/gate.sh` once.
