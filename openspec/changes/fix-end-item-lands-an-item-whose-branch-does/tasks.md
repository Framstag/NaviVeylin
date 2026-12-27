# Tasks — end-item lands an item whose branch does not carry the change it names

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7d for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-9.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `run#anItemWhoseChangeTheBranchLacksIsNotLanded`: a tier-B item whose prepared change the run copied and
      recorded, with the worker's tree lacking it, must end `blocked` with `LOOP-CHANGE-MISSING` naming
      `openspec/changes/add-prepared-change`, with no `pr create` and no `issue close`.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#anItemWhoseChangeTheBranchLacksIsNotLanded'` fails on
      base `f932237ff39b977ad4a6d264ee737639b4c712ff` with `an item whose branch lacks its change is blocked, not
      landed` — `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`,
      `2026-12-20T13:44:50Z`).

## 2. The guard, the run reading, and the fixture

- [x] 2.1 `tools/loop/worktree.sh` — add `change_on_branch <change>` accepting the live change directory or its
      archived twin under the profile's `LOOP_CHANGE_SOURCE_DIR`, and call it from `cmd_end_item` after the commits;
      when `.changeCopies["<issue>"].change` is set and the branch lacks it, print the `LOOP-CHANGE-MISSING` line and
      return 1.
      Verify: the new case passes on `end-item` and the message names `<family>/<change>`.
- [x] 2.2 `tools/loop/run.sh` — read a refused `end-item` (`commit_refused=1`) as a blocked `commit-refused` item
      whether or not its fix commit moved HEAD, so the refusal's line travels into the item's note and no request is
      opened.
      Verify: the new case records `.items[0].result == blocked`, its note contains `LOOP-CHANGE-MISSING`, and
      `gh.log` has no `pr create`/`issue close`.
- [x] 2.3 `tools/loop/tests/loop-cases.sh` — `tier_b_change` commits the prepared change at creation (`git add -f` and
      a commit) so the fixture's branch carries the change the item names; first reproduce
      `clean#aConsumedChangeIsReported` with `run.sh`'s streams kept, per the recorded decision of 2026-12-17 12:05 on
      #1393, and record which hunk trips.
      Verify: `clean#aConsumedChangeIsReported`, `clean#aSecondRunFindsNothing`,
      `clean#aConsumedSourceIsReadDurably`, `clean#aChangeWorkedInSlicesIsKept` and the other `tier_b_change` cases
      pass, with `evidence/reproduction-clean.log` recorded before the fixture change.

## 3. Records and structure

- [x] 3.1 `guidelines/Backlog.recipes.md` section 7d — add the paragraph stating that `end-item` refuses a branch that
      carries neither the item's change nor its archived twin with `LOOP-CHANGE-MISSING`.
      Verify: the section names the refusal and `tools/check-rule-routes.sh` passes.
- [x] 3.2 `tools/loop/layout.tsv` — raise the `worktree.sh` and `run.sh` bounds to their new line counts with the
      reason, and add `change_on_branch` to `worktree.sh`'s owned functions.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#noEngineFileExceedsItsBound'` and
      `driver#anOwnedFunctionIsInItsOwnersFile` pass.

## 4. Falsification and evidence

- [x] 4.1 Revert-check the new guard: remove `change_on_branch`'s refusal (or the call in `cmd_end_item`), confirm
      `run#anItemWhoseChangeTheBranchLacksIsNotLanded` fails for the missing refusal, restore, and record both runs
      in `evidence/`.
- [x] 4.2 Copy the focused and structural evidence into `evidence/`, run `bash tools/loop/evidence-check.sh
      openspec/changes/fix-end-item-lands-an-item-whose-branch-does --root .`, and fix what it refuses.
- [x] 4.3 Run the project's gate once and archive the change with its evidence before the gate.
