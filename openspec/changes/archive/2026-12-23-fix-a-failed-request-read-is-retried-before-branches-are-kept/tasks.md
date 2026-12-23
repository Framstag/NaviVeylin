# Tasks: fix-a-failed-request-read-is-retried-before-branches-are-kept

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/worktree.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `worktree#aFailedRequestReadIsRetriedBeforeBranchesAreKept`: a first read of the open pull requests fails and
      the next answers, so the landed remote head is removed; a later always-failing read keeps the ref and the
      summary names `1 kept (the open pull requests could not be read)`. Register the name and dispatch arm.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'worktree#aFailedRequestReadIsRetriedBeforeBranchesAreKept'`
      fails on the base (`evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`, 2026-12-23T09:41:47Z).
- [x] 1.2 `tools/loop/layout.tsv` — raise the `lib.sh`, `tests/cases/worktree.sh` and `tests/loop-case-index.sh`
      rows to fit the change and the new case with their reasons.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case driver#noEngineFileExceedsItsBound` passes.

## 2. The fix

- [x] 2.1 `tools/loop/loop.conf` — record `LOOP_RETRY_OPEN_PRS_MAX` and `LOOP_RETRY_OPEN_PRS_DELAYS` with
      environment-overridable defaults.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'worktree#aFailedRequestReadIsRetriedBeforeBranchesAreKept'` passes.
- [x] 2.2 `tools/loop/lib.sh` — make `loop_open_pull_request_heads` retry a failed read up to the recorded cap,
      waiting the recorded delays, and keep its 0/1 return contract.
      Verify: the new case and `run#theRemoteSweepKeepsAnOpenPullRequest` pass.
- [x] 2.3 `tools/loop/tests/loop-mutations.sh` — record `1516.1` (drop the retry) and `1516.2` (drop the unread
      mark) so both invariants go red on the new case and green on restore.
      Verify: `bash tools/loop/tests/loop-mutations.sh --only '1516.1 1516.2'` — red, restore, green
      (`evidence/mutation-1516.log`).

## 3. The prose and the delta

- [x] 3.1 `guidelines/Backlog.recipes.md` section 7d — state that the sweep retries a failed read of the open pull requests
      within its recorded bound and keeps every remote ref naming the count when it still fails.
      Verify: `tools/look.sh --section '7d' --path guidelines/Backlog.recipes.md` carries both.
- [x] 3.2 `openspec/changes/fix-a-failed-request-read-is-retried-before-branches-are-kept/specs/agent-issue-loop/spec.md`
      — modify "The run's end sweeps the branches it made" and add the scenario naming the new case, within the
      500-character requirement bound.
      Verify: `bash tools/check-openspec-hygiene.sh` reports the over-long count at or under the baseline.
