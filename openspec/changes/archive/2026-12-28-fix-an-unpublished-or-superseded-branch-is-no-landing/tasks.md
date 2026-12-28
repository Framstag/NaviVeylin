# Tasks — The land queue names only a published branch whose item has not landed

## 1. Red test and fix

- [x] 1.1 Write the two red cases `report#aBranchTheForgeDoesNotHoldIsNoAction` and
  `report#aLandedItemsBranchIsNoAction` in `tools/loop/tests/cases/report.sh`, add their rows/arms to
  `tools/loop/tests/loop-case-index.sh`, and record the red-on-HEAD run XML (`tests=2 failures=2 errors=0`,
  2026-12-28T12:16:24Z) as `evidence/red-on-HEAD.xml`. Verification: both cases fail on HEAD with the
  unpublished and superseded branch named as a landing.
- [x] 1.2 Implement the single eligibility check in the land-action loop of `tools/loop/report.sh` (forge holds
  the branch; base does not already name the item `(#N)`). Verification:
  `bash tools/loop/tests/loop-selftest.sh --case report#aBranchTheForgeDoesNotHoldIsNoAction` and
  `--case report#aLandedItemsBranchIsNoAction` both PASS; recorded in `evidence/green-cases.log`.
- [x] 1.3 Realign the fixtures that expect a landing from a branch: publish the branch in
  `report#landedBranchesAreNamedAsRemovable`, `report#actionsNameDecisionAndBranch` and
  `project_with_every_action_class` (`tools/loop/tests/loop-cases.sh`). Verification: each affected report case
  PASSes (`report#landedBranchesAreNamedAsRemovable`, `report#actionsNameDecisionAndBranch`,
  `report#theActionListLeadsWithItsCounts`, `report#theFullActionListIsPrintedOnRequest`,
  `report#landedBranchIsNoAction`, `report#anUnmergeableItemNamesItsLanding`,
  `report#theRefusedLandingIsReadFromTheRecord`).

## 2. Invariants and bookkeeping

- [x] 2.1 Add mutation records `1765.1` (forge check) and `1765.2` (base-landed check) to
  `tools/loop/tests/loop-mutations.sh`. Verification:
  `bash tools/loop/tests/loop-mutations.sh --only 1765.1,1765.2` reports both RED and restored green.
- [x] 2.2 Raise the `tools/loop/layout.tsv` bounds with reasons for `report.sh`, `tests/cases/report.sh` and
  `tests/loop-case-index.sh`. Verification:
  `bash tools/loop/tests/loop-selftest.sh --case driver#noEngineFileExceedsItsBound` PASSes.
- [x] 2.3 State the land queue's eligibility rule in `guidelines/Backlog.recipes.md` section 7e, carrying
  `LOOP-ROUTE: guidelines/Backlog.recipes.md §7e`. Verification: `tools/check-doc-routes.sh`,
  `tools/check-rule-routes.sh` and `tools/check-openspec-hygiene.sh` report no refusal.
- [x] 2.4 Confirm no new capability id needs a `tools/feature-list/specs.json` row: the delta is under the already
  classified `agent-issue-loop` id. Verification:
  `openspec validate fix-an-unpublished-or-superseded-branch-is-no-landing --strict` passes.

## 3. Verification and archive

- [x] 3.1 Run the deterministic checks the gate's scope map selects — `check-doc-routes.sh`, `check-rule-routes.sh`, `check-openspec-hygiene.sh`, `check-todo-references.sh`, `check-case-names.sh`, `check-doc-values.sh`, `gen-feature-list.sh --check-classification`, `driver#everyCaseDeclaresTheFilesItCanReach` and `driver#noEngineFileExceedsItsBound` — and confirm no refusal.
- [x] 3.2 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-an-unpublished-or-superseded-branch-is-no-landing --root .`
  from the change root (PASS), then archive the change with `openspec archive --yes`. The project gate is run once by
  the run's own gate step after the archive, and the XMLs it cites are copied into `evidence/`.
