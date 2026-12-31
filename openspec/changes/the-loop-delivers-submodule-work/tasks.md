# Tasks

## 1. Pre-screen admits submodule items (`agent-issue-loop` — A submodule fix is queued like any other item)

- [ ] 1.1 Remove the submodule refusal from `tools/loop/prescreen.sh`: delete
  `states_the_fix_lands_in_the_submodule` and its `decision_verdict` clause so neither the marker line nor a path
  naming the module changes the verdict. Flip `prescreen#aFixInTheSubmoduleIsAPersonsPatch` into
  `prescreen#aSubmoduleFixIsQueuedWork` in `tools/loop/tests/loop-cases.sh` and realign the
  `tools/loop/tests/fixtures/scenarios/submodule/issues.json` items to expect `eligible`; verify with
  `bash tools/loop/tests/loop-selftest.sh --case prescreen#aSubmoduleFixIsQueuedWork` and
  `bash tools/loop/tests/loop-selftest.sh --case prescreen#aQuotedSubmodulePathIsEvidenceNotAClaim` (parent spec:
  `agent-issue-loop` — A submodule fix is queued like any other item).
- [ ] 1.2 Update `tools/loop/tests/loop-mutations.sh`: retire the mutation that relaxed the marker anchor to a
  substring match (its rule is gone) and add the mutation that makes a submodule item refuse again, naming
  `prescreen#aSubmoduleFixIsQueuedWork` as the case that must fail; verify
  `bash tools/loop/tests/loop-mutations.sh --list` and `bash tools/loop/tests/loop-mutations.sh --check`.
- [ ] 1.3 Revert-check the admission rule: mutate `prescreen.sh` to answer `decision_verdict` for a marker line,
  confirm `prescreen#aSubmoduleFixIsQueuedWork` fails, restore, forced green; record both runs in
  `evidence/`.
- [ ] 1.4 Remove the marker paragraph from `.pi/skills/create-issue/SKILL.md` and the pre-screen submodule
  paragraph from `guidelines/Backlog.md` §7 (name the new route: commit on the module branch, focused upstream PR);
  verify `bash tools/check-doc-routes.sh` and `bash tools/check-rule-routes.sh`.

## 2. Run commits and pushes on the module branch (`agent-issue-loop` — The run commits and pushes a submodule fix on the module branch)

- [ ] 2.1 Add `LOOP_SUBMODULE_BRANCH="naviveylin-local"` and `LOOP_SUBMODULE_UPSTREAM_BASE="master"` to
  `tools/loop/loop.conf` beside `LOOP_SUBMODULE_PATH`, and add the module path to `LOOP_GATE_COMPILED_PATTERNS`;
  read them through `loop_conf_value` only; verify `bash tools/check-portability.sh` passes (no project value in an
  engine file).
- [ ] 2.2 Extend `tools/loop/worktree.sh`: in `sync_submodule` keep the worktree's module clone on the configured
  module branch at the base pin when it is not already there; in `cmd_end_item` and `cmd_commit_interrupted`
  commit tracked and untracked module changes on that branch with `loop_commit_identity` (`fix: <slug> (#<issue>)`)
  before the parent `git add -A` records the bumped gitlink. Verify with the new case
  `worktree#aSubmoduleChangeIsCommittedAndPinned` (extends the fake-submodule fixture in
  `tools/loop/tests/loop-cases.sh`) and the existing `run-5.sh` submodule cases still pass
  `bash tools/loop/tests/loop-selftest.sh --case worktree#aSubmoduleChangeIsCommittedAndPinned` (parent spec:
  `agent-issue-loop` — The run commits and pushes a submodule fix on the module branch).
- [ ] 2.3 Add the module publish arm in `tools/loop/leftovers.sh` (beside `push_branch`): fetch the module origin,
  and when `origin/<LOOP_SUBMODULE_BRANCH>` has moved, rebase the item's module commit(s) onto the remote tip,
  update the parent gitlink to the rebased commit and commit it, then push the branch fast-forward (never force);
  fail the item with the git message recorded when fetch or push refuses. Verify with
  `worktree#aSubmoduleCommitIsRebasedOntoTheRemoteBranch` and `bash tools/loop/tests/loop-selftest.sh --case
  worktree#aSubmoduleCommitIsRebasedOntoTheRemoteBranch` (parent spec: `agent-issue-loop` — The run commits and
  pushes a submodule fix on the module branch).
- [ ] 2.4 Revert-check the fast-forward rule: mutate the module push to add `--force`, confirm
  `worktree#aSubmoduleCommitIsRebasedOntoTheRemoteBranch` fails, restore, forced green; record both runs.
- [ ] 2.5 Keep item module work through leftovers/adoption: in `tools/loop/leftovers.sh` make
  `submodule_only_dirt`/`place_submodule_pin` keep a module commit owned by an item and make
  `park_dirty_submodules` not park a branch the item committed; teach `branch_state_of`/`adopt_finished_attempt`
  to read the module branch state so a resumed attempt carries its module commit. Verify the existing submodule
  cases in `tools/loop/tests/cases/run-5.sh` and the new case
  `worktree#aSubmoduleChangeIsCommittedAndPinned` stay green, plus the leftover/adopt cases in the loop suite.

## 3. Focused upstream request (`agent-issue-loop` — The run opens a focused upstream request for a submodule fix; A refused submodule request leaves the parent landing standing)

- [ ] 3.1 Add the focused request arm in `tools/loop/leftovers.sh`: cut a branch from
  `<LOOP_SUBMODULE_UPSTREAM_BASE>` in the module clone, cherry-pick the item's module commit(s) onto it, push it,
  run `gh pr create` with the module as the working repository against the upstream base, and return the request
  number and URL; emit a `submodule-pr-opened` event (register it in `tools/loop/events.tsv`) and record it in the
  item's record (`run.sh`/`state-*.sh` new `submoduleRequest` fields). Verify with
  `run#aSubmoduleFixOpensAFocusedUpstreamRequest` (parent spec: `agent-issue-loop` — The run opens a focused
  upstream request for a submodule fix).
- [ ] 3.2 Make a cherry-pick conflict, refused branch push or refused forge create non-blocking: the run records
  the refusal and its cause in the item's record and continues the parent publish/landing on the pushed module
  commit. Verify with `run#aRefusedSubmoduleRequestStillLandsTheParent` (parent spec: `agent-issue-loop` — A
  refused submodule request leaves the parent landing standing).
- [ ] 3.3 Guard the no-merge rule: `close-arm.sh` asks the forge to merge only the parent request number, never
  the recorded submodule request; add the case `land#theSubmoduleRequestIsNeverMerged` asserting no merge
  invocation names the module request. Verify with
  `bash tools/loop/tests/loop-selftest.sh --case land#theSubmoduleRequestIsNeverMerged` (parent spec:
  `agent-issue-loop` — The run opens a focused upstream request for a submodule fix).
- [ ] 3.4 Revert-check the no-merge guard: mutate `close-arm.sh` to also ask the forge to merge the recorded
  module request, confirm `land#theSubmoduleRequestIsNeverMerged` fails, restore, forced green; record both runs.
- [ ] 3.5 Revert-check the refusal path: mutate the request arm to fail the item on a cherry-pick conflict, confirm
  `run#aRefusedSubmoduleRequestStillLandsTheParent` fails, restore, forced green; record both runs.
- [ ] 3.6 Update `tools/loop/layout.tsv` bounds and `tools/loop/shared.tsv` owners for every file and function
  added; verify `bash tools/loop/tests/loop-selftest.sh --case driver#everyCaseDeclaresTheFilesItCanReach`,
  `bash tools/check-portability.sh` and `bash tools/loop/tests/loop-mutations.sh --check`.

## 4. Review and gate cover the module change (`agent-issue-loop` — A submodule change is gated and reviewed as a change)

- [ ] 4.1 Extend `write_review_diff` (`tools/loop/evidence.sh`) to append the module's own diff
  (`git -C <module> diff <base-pin>..<module-head>`, or the refused round's module head for a correction round) as
  a labelled section, and extend `loop_change_identity` (`tools/loop/lib.sh`) to digest the module diff so the
  review identity matches the gate record. Verify with `evidence#theReviewDiffCarriesASubmoduleChange` (parent
  spec: `agent-issue-loop` — A submodule change is gated and reviewed as a change).
- [ ] 4.2 Make the gate see the submodule delta: the module path in `LOOP_GATE_COMPILED_PATTERNS` makes a
  submodule-only delta owe the compiled step; add the case `gate#aSubmoduleDeltaOwesTheCompiledStep` on the gate
  fixture. Verify with `bash tools/loop/tests/loop-selftest.sh --case gate#aSubmoduleDeltaOwesTheCompiledStep`
  (parent spec: `agent-issue-loop` — A submodule change is gated and reviewed as a change).
- [ ] 4.3 Revert-check the review-diff rule: mutate `write_review_diff` to skip the module section, confirm
  `evidence#theReviewDiffCarriesASubmoduleChange` fails, restore, forced green; record both runs.
- [ ] 4.4 Revert-check the compiled-step rule: mutate `LOOP_GATE_COMPILED_PATTERNS` out of `loop.conf`, confirm
  `gate#aSubmoduleDeltaOwesTheCompiledStep` fails, restore, forced green; record both runs.

## 5. Suite, documentation and the parked items

- [ ] 5.1 Run the whole loop self-test over the change
  (`bash tools/loop/tests/loop-selftest.sh --from-git {base} --tier fast`) and the mutation check
  (`bash tools/loop/tests/loop-mutations.sh --check`); update the case count wherever it is recorded so
  `tools/loop-selftest.sh --list` agrees.
- [ ] 5.2 Verify the docs and spec gates: `openspec validate the-loop-delivers-submodule-work --strict`,
  `bash tools/check-openspec-hygiene.sh`, `bash tools/check-doc-routes.sh`, `bash tools/check-rule-routes.sh`,
  `bash tools/check-change-readiness.sh openspec/changes/the-loop-delivers-submodule-work`.
- [ ] 5.3 One-time label repair for items the old rule parked: clear `agent/needs-decision` and the `status/on-hold`
  hold on #30 and #1824 through `tools/issues/update.sh` so they re-enter the queue as
  `agent/eligible`/`status/open`; verify with `bash tools/issues/list.sh --id 30` and `--id 1824` (parent spec:
  `agent-issue-loop` — A submodule fix is queued like any other item).
- [ ] 5.4 Update `guidelines/DesignNative.md` §5 to state the loop's permission on the module: commit and push on
  `naviveylin-local`, focused upstream pull request, never a merge; verify the rule-routes check for the edited
  guidelines files.
