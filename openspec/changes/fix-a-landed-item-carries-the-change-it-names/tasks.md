# Tasks — a landed item carries the change it names

Reference: `proposal.md` for the evidence, `design.md` for the single fix and the alternatives the tree eliminated,
`guidelines/Backlog.recipes.md` §7d for the landing paragraph, and `openspec/specs/agent-issue-loop/spec.md` for the
requirement the delta adds.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-9.sh` — `run#anItemWhoseChangeTheBranchLacksIsNotLanded`: a run on a branch that
      carries neither the live change nor its archived twin records the item `blocked`, its note carries
      `LOOP-CHANGE-MISSING` and the change path, no change request is opened, and a branch carrying the archived twin
      still lands.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#anItemWhoseChangeTheBranchLacksIsNotLanded'` fails
      with the guard absent with `expected 'blocked', got 'done'` — `evidence/red-on-HEAD.log`,
      `evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`, `2026-12-18T16:54:52Z`).
- [x] 1.2 `tools/loop/tests/loop-case-index.sh` — one row and one arm for the case.
      Verify: `bash tools/loop/tests/loop-selftest.sh --list` names it.

## 2. The guard and the record that proves it can fail

- [x] 2.1 `tools/loop/worktree.sh` — `change_on_branch` accepts the live or archived change on HEAD; `cmd_end_item`
      refuses a branch carrying neither with `LOOP-CHANGE-MISSING`, naming the family and change, and returns the
      branch to its starting head.
      Verify: the case passes — `evidence/after-change.log`, `evidence/after-change.xml` (`XML tests=1 failures=0`).
- [x] 2.2 `tools/loop/tests/loop-mutations.sh` — record 1452.1 mutates the guard so the case must notice.
      Verify: `bash tools/loop/tests/loop-mutations.sh --only 1452.1` red then green —
      `evidence/mutation-1452-1.log`.

## 3. The fixture clean# owes the guard

- [x] 3.1 `tools/loop/tests/loop-cases.sh` — `tier_b_change` commits the prepared change at creation, the recorded
      decision on #1393, so clean# lands its item with the plan on the branch.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'clean#aConsumedChangeIsReported'` passes, beside the
      affected cases — `evidence/focused-cases.log`, `evidence/focused-cases.xml`.

## 4. Tables, guideline and classification

- [x] 4.1 `tools/loop/layout.tsv`, `tools/loop/shared.tsv` — restated bounds for the four grown files, the new
      `change_on_branch` owner and the two shared readers.
      Verify: `driver#noEngineFileExceedsItsBound`, `driver#anOwnedFunctionIsInItsOwnersFile`,
      `driver#theSharedNamesAreDeclared` and `driver#theSourceOrderIsDeclared` pass.
- [x] 4.2 `guidelines/Backlog.recipes.md` §7d — the paragraph stating the branch carries the plan; route
      `guidelines/Backlog.recipes.md` §7d.
      Verify: `tools/check-doc-routes.sh` and `tools/check-rule-routes.sh` pass.
- [x] 4.3 `specs/agent-issue-loop/spec.md` — the delta's requirement and its two scenarios, both naming
      `run#anItemWhoseChangeTheBranchLacksIsNotLanded`; `agent-issue-loop` is already classified `build-tooling`,
      non-user-visible in `tools/feature-list/specs.json`, so the delta introduces no unnamed id.
      Verify: `bash tools/loop/evidence-check.sh <change-dir> --root .` passes.
