# Proposal: fix-a-failed-request-read-is-retried-before-branches-are-kept

## Why

**Root cause.** `loop_open_pull_request_heads` (`tools/loop/lib.sh:1247`) asks `gh pr list` once and returns 1 on
any failure, so `cmd_prune_landed` (`tools/loop/worktree.sh:1229`) sets `pr_unread=1` and keeps every remote ref;
nothing retries the read before the sweep gives up on it (issue #1516).

**Evidence** ⊨:

- Red on the base `b43d8cc280035965b0c478e5e8b925e0adc99f0c`: `worktree#aFailedRequestReadIsRetriedBeforeBranchesAreKept`
  fails with `the sweep did not remove the landed head after retrying the failed read: 'removed
  origin/fix/issue-1-landed' not found in: kept origin/fix/issue-1-landed — the open pull requests could not be
  read` — `tests=1 failures=1` (2026-12-23T09:41:47Z; `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`).
- The count line exists and is preserved: `tools/loop/worktree.sh:1304` prints
  `<n> kept (the open pull requests could not be read)` on the summary line when the read still fails.
- Surface census: `tools/look.sh 'loop_open_pull_request_heads|pr_heads|pr_unread|kept_unread'` → `LOOK: 14 matches
  in 7 files`; the engine sites are `tools/loop/lib.sh` (1) and `tools/loop/worktree.sh` (8), with the case in
  `tools/loop/tests/cases/worktree.sh` and its arm in `tools/loop/tests/loop-case-index.sh`.

surface: 14 matches in 7 files; 1 case added, 1 existing case rewritten (run-4 read-fail override), 1 index arm,
3 layout bounds raised, 1 mutation pair (1516.1, 1516.2), 1 guideline paragraph — tools/look.sh
'loop_open_pull_request_heads|pr_heads|pr_unread|kept_unread'

## What Changes

- `loop_open_pull_request_heads` retries the read of the open pull requests a bounded number of times, waiting the
  recorded delays between attempts, and returns 1 only when the retries are exhausted.
- `tools/loop/loop.conf` records the retry cap and delays as `LOOP_RETRY_OPEN_PRS_MAX` and
  `LOOP_RETRY_OPEN_PRS_DELAYS`, overridable from the environment like the other poll/retry keys.
- When the read still fails, `cmd_prune_landed` keeps every remote ref and its existing summary line names how many
  it kept; a landed branch is removed once a retried read answers.
- `guidelines/Backlog.recipes.md` section 7d states the bounded retry of the request read.

**Guideline route.**

LOOP-ROUTE: guidelines/Backlog.recipes.md §7d
