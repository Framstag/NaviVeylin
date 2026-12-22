# Tasks — a base-carried change is not overwritten and a change owing no item refuses its item

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix and the alternatives the
tree eliminated, and `guidelines/Backlog.md` section 6 for the paragraph that gains the rule.

## 1. The red cases, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-9.sh`, `tools/loop/tests/cases/prescreen.sh`,
      `tools/loop/tests/loop-case-index.sh` and `tools/case-harnesses.json` — add
      `run#aChangeTheBaseCarriesIsNotOverwrittenFromTheTree` and `changes#aChangeWithNoIssueIsAccepted` with their
      case-index arms and the `changes` harness group.
      Verify: the cases fail on base `f3b951605d1ca93005d6441ff865953ac5aa82d1` with `the copy-in replaced a change the
      base already carries` and `an item whose change owes no item leaves nothing eligible: expected '3', got '0'` —
      `evidence/red-run-on-HEAD.log`/`.xml`, `evidence/red-changes-on-HEAD.log`/`.xml` (`XML tests=1 failures=1`,
      `2026-12-22T17:45:42Z`).
- [x] 1.2 The cases' first-line `# files:` declarations name every file the fix touches.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#everyCaseDeclaresTheFilesItCanReach'` passes —
      `evidence/check-decl.log`.

## 2. The fix

- [x] 2.1 `tools/loop/worktree.sh` — `copy_named_change` refuses when `gitw cat-file -e "HEAD:$rel"` succeeds,
      naming `HEAD:$rel` and `$src`.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#aChangeTheBaseCarriesIsNotOverwrittenFromTheTree'`
      passes — `evidence/after-change.log`, `evidence/after-change.xml`.
- [x] 2.2 `tools/loop/lib.sh` — `loop_change_restore`'s refusal names the live copy `$target` and the archived
      directory `$archived`.
      Verify: the same case's restore arm exits 1 and its output names both paths.
- [x] 2.3 `tools/loop/prescreen.sh` — a named change whose `.openspec.yaml` declares `x-issue: none` sets a
      `LOOP-CHANGE-READY: refused change-unreadable=…` refusal before the readiness gate, leaving the item
      `change-not-ready` with the change directory as evidence and no child started.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'changes#aChangeWithNoIssueIsAccepted'` passes —
      `evidence/after-change.log`, `evidence/after-change.xml`.

## 3. The record and the bounds

- [x] 3.1 `guidelines/Backlog.md` section 6 — one sentence records the `x-issue: none` refusal and that a
      base-carried change is not overwritten, with both copy and restore naming both paths.
      Verify: `tools/look.sh --section '^## 6\.' --path guidelines/Backlog.md` carries the sentence.
- [x] 3.2 `tools/loop/layout.tsv` — raise the five grown rows (`prescreen.sh` 1136, `worktree.sh` 1578,
      `tests/cases/prescreen.sh` 1736, `tests/cases/run-9.sh` 726, `tests/loop-case-index.sh` 853) with their reasons.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#noEngineFileExceedsItsBound'` passes —
      `evidence/check-bound.log`.

## 4. Verification

- [x] 4.1 `bash tools/loop/evidence-check.sh openspec/changes/archive/2026-12-22-fix-a-base-carried-change-and-a-change-owing-no-item --root .`
      passes — `evidence/evidence-check.log`.
- [x] 4.2 Archive the change with `openspec archive --yes` and run `./tools/loop/gate.sh` once; its `LOOP-GATE:` line
      is quoted in the worker report.
