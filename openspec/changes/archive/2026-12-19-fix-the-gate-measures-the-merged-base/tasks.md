# Tasks — the gate measures the merged base for structural checks

Reference: `proposal.md` for the evidence, `design.md` for the single fix and the alternatives the tree eliminated,
and `guidelines/Backlog.recipes.md`, section 7c for the paragraph that gains the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/gate.sh` — `gate#aStructuralCheckMeasuresTheMergeWithTheMovedBase` sets up an item
      tree that is green and a moved base branch whose compared file changed, then asserts the gate exits 1, prints
      `LOOP-GATE-MERGE: ./check-pair`, names `notes#theTwoFilesAgree`, and leaves no `merged-tree` worktree.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'gate#aStructuralCheckMeasuresTheMergeWithTheMovedBase'`
      fails on the base with `expected '1', got '0'` — `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`
      (XML `tests="1" failures="1"`).
- [x] 1.2 The case is declared in `loop_shell_cases` and dispatched in `tools/loop/tests/loop-case-index.sh`.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#everyCaseDeclaresTheFilesItCanReach'` passes.

## 2. The fix and the record that proves it can fail

- [x] 2.1 `tools/loop/gate.sh` — read `LOOP_GATE_MERGED_STEPS`, resolve the base branch's current commit, and for an
      owed command the profile names there prepare one detached `merged-tree` worktree at HEAD carrying the item's
      uncommitted work, merge the base with `--no-commit --no-ff`, run the step in it, print `LOOP-GATE-MERGE: <cmd>`,
      and remove the tree on exit.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'gate#aStructuralCheckMeasuresTheMergeWithTheMovedBase'`
      passes — `evidence/after-change.log`, `evidence/after-change.xml`.
- [x] 2.2 `tools/loop/loop.conf` — add `LOOP_GATE_MERGED_STEPS` naming the structural checks whose subject is a
      comparison between files.
      Verify: the focused case passes with the committed profile and `bash tools/check-portability.sh`.
- [x] 2.3 `tools/loop/layout.tsv` — raise the `gate.sh`, `tests/cases/gate.sh` and `tests/loop-case-index.sh`
      bounds and add the four new functions to `gate.sh`'s owned list with the reason beside it.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#noEngineFileExceedsItsBound'` and
      `bash tools/loop/tests/loop-selftest.sh --case 'driver#anOwnedFunctionIsInItsOwnersFile'` pass.

## 3. The rule and the evidence before the gate

- [x] 3.1 `guidelines/Backlog.recipes.md`, section 7c — add the paragraph that a structural check is measured over the merge
      the request will build, naming `LOOP_GATE_MERGED_STEPS`.
      Verify: `bash tools/check-doc-routes.sh` and `bash tools/check-rule-routes.sh` pass.
- [x] 3.2 Run the deterministic checks the gate's scope map selects and keep their output under `evidence/`; then
      `bash tools/loop/evidence-check.sh` passes on this change before the archive.
