# Tasks — a landed item carries the change it names

Reference: `proposal.md` for the evidence, `design.md` for the single fix and the alternatives the tree eliminated,
`guidelines/Backlog.recipes.md` "Refusals, records and the landing" for the landing paragraph, and `openspec/specs/agent-issue-loop/spec.md` for the
requirement the delta adds.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-9.sh` — `run#anItemWhoseChangeTheBranchLacksIsNotLanded`: a run on a branch that
      carries neither the live change nor its archived twin records the item `blocked`, its note carries
      `LOOP-CHANGE-MISSING` and the change path, no change request is opened and the item is not closed; and a
      branch carrying the archived twin is accepted by `end-item` and committed.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#anItemWhoseChangeTheBranchLacksIsNotLanded'` fails
      with the guard absent with `expected 'blocked', got 'done'` — `evidence/red-on-HEAD.log`,
      `evidence/red-on-HEAD.xml` (`tests="1" failures="1"`).
- [x] 1.2 `tools/loop/tests/loop-case-index.sh` — one row and one arm for the case.
      Verify: `bash tools/loop/tests/loop-selftest.sh --list` names it.

## 2. The guard, the run reading and the record that proves it can fail

- [x] 2.1 `tools/loop/worktree.sh` — `change_on_branch` accepts the live or archived change on HEAD; `cmd_end_item`
      refuses a branch carrying neither with `LOOP-CHANGE-MISSING`, naming the family and the change, and returns
      non-zero.
      Verify: the case passes — `evidence/after-change.log`, `evidence/after-change.xml`
      (`tests="1" failures="0"`).
- [x] 2.2 `tools/loop/run.sh` — a refused `end-item` (`commit_refused=1`) is classified `blocked` before the
      `head_now = base` arm, so the refusal travels into the item's note and no request is opened whether or not a
      first commit moved HEAD.
      Verify: the case's note carries `LOOP-CHANGE-MISSING`, `gh.log` has no `pr create`/`issue close`, and the
      archived-twin branch is accepted.
- [x] 2.3 `tools/loop/tests/loop-mutations.sh` — record 1452.1 mutates the guard so the case must notice; record
      892.1 realigns to the new `run.sh` bound.
      Verify: `bash tools/loop/tests/loop-mutations.sh --only 1452.1` red then green —
      `evidence/mutation-1452-1.log`; `loop-mutations.sh --check` passes.

## 3. The clean# reproduction

- [x] 3.1 Reproduce `clean#aConsumedChangeIsReported` with `run.sh`'s streams kept and leave `loop-cases.sh` as it
      stands: with the guard, the item lands, its first commit carries the copied change, and clean# reports the
      consumed source — `evidence/reproduction-clean.log`, `evidence/reproduction-clean.xml`
      (`tests="1" failures="0"`). A pre-committed fixture change lets `end-item` remove the source (issue #1455) and
      breaks clean#, so the recorded decision on #1393 resolved to no fixture change.

## 4. Tables, guideline and classification

- [x] 4.1 `tools/loop/layout.tsv`, `tools/loop/shared.tsv` — restated bounds for the grown files, the new
      `change_on_branch` owner and the two shared readers.
      Verify: `driver#noEngineFileExceedsItsBound`, `driver#anOwnedFunctionIsInItsOwnersFile`,
      `driver#theSharedNamesAreDeclared` and `driver#theSourceOrderIsDeclared` pass.
- [x] 4.2 `guidelines/Backlog.recipes.md` "Refusals, records and the landing" — the paragraph stating the branch
      carries the plan; route `guidelines/Backlog.recipes.md` (id 7d).
      Verify: `tools/check-doc-routes.sh` and `tools/check-rule-routes.sh` pass.
- [x] 4.3 `specs/agent-issue-loop/spec.md` — the delta's requirement and its two scenarios, both naming
      `run#anItemWhoseChangeTheBranchLacksIsNotLanded`; `agent-issue-loop` is already classified `build-tooling`,
      non-user-visible in `tools/feature-list/specs.json`, so the delta introduces no unnamed id.
      Verify: `bash tools/loop/evidence-check.sh <change-dir> --root .` passes.
