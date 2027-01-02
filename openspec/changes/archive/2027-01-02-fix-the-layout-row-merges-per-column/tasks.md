# Tasks — the rebase merges a declaration row by each column's rule

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7d for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/worktree.sh` — extend
      `worktree#theBranchIsRebasedOntoTheBaseBeforeItIsPublished` with the base-added owner and branch-raised bound,
      the sorted union assertion, and the double-claim refusal.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'worktree#theBranchIsRebasedOntoTheBaseBeforeItIsPublished'`
      fails on the base with `the rebased row keeps the base's new owner beside the branch's raised bound, sorted and
      deduplicated: expected '80|retire_completed_containers retire_old', got '50|retire_old
      retire_completed_containers\n80|retire_old'` — `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`
      (`XML tests=1 failures=1`).

## 2. The per-column merge and the worktree write

- [x] 2.1 `tools/loop/worktree.sh` — the layout arm merges each column by its rule (bound = larger, `owns` = sorted
      union, double claim refused) and every arm writes its fixed rows to `"$worktree/$f"`.
      Verify: the extended case passes (`evidence/after-change.log`), and `bash tools/loop/tests/loop-selftest.sh
      --group worktree` is green (46 cases).
- [x] 2.2 `tools/loop/layout.tsv` — the `worktree.sh` row's bound is raised to 1 730 with its reason.
      Verify: `tools/loop/tests/loop-selftest.sh --case 'driver#noEngineFileExceedsItsBound'` and
      `--case 'driver#anOwnedFunctionIsInItsOwnersFile'` pass.
- [x] 2.3 Revert-check: with the write fix in place, remove the base side of the `owns` union so the row keeps the
      branch's cell alone; the extended case must fail on the missing owner; restore.
      Verify: `evidence/revert-check.log` (red) and the case green again.
- [x] 2.4 `guidelines/Backlog.recipes.md` section 7d — the paragraph stating the declaration-conflict resolution, the
      per-column layout merge and the double-claim refusal, naming the guard.

## 3. Evidence and archive

- [x] 3.1 copy the red and green XMLs/logs into the change's `evidence/` and the item's evidence directory.
- [x] 3.2 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-layout-row-merges-per-column --root .` is green.
- [x] 3.3 `openspec validate fix-the-layout-row-merges-per-column --strict` is green, then `openspec archive
      fix-the-layout-row-merges-per-column --yes`.
