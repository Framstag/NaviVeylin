# Design: fix-a-failed-request-read-is-retried-before-branches-are-kept

## Root cause

`loop_open_pull_request_heads` (`tools/loop/lib.sh:1247`) performs one `gh pr list` read and returns 1 on any
failure. `cmd_prune_landed` (`tools/loop/worktree.sh:1229`) maps that status to `pr_unread=1` and keeps every
remote ref, so one unread answer costs the whole remote arm with no second attempt.

## The single fix

- `loop_open_pull_request_heads` loops over the read: on a successful `gh pr list` and `jq` parse it prints the head
  names and returns 0; on a failure it waits the next delay read from `LOOP_RETRY_OPEN_PRS_DELAYS` until
  `LOOP_RETRY_OPEN_PRS_MAX` retries are spent, then returns 1.
- `LOOP_RETRY_OPEN_PRS_MAX` (2) and `LOOP_RETRY_OPEN_PRS_DELAYS` (`2 5`) are recorded in `tools/loop/loop.conf`
  with `${KEY-default}` so an environment value wins, as with `LOOP_PR_MERGE_WAIT_SECONDS`.
- `cmd_prune_landed` keeps its existing output: the per-branch kept lines and the summary line
  (`tools/loop/worktree.sh:1304`) that names `<n> kept (the open pull requests could not be read)` when every retry
  has failed.

## Alternatives the evidence eliminated

- **Rely on the `tools/issues/lib.sh` gh seam retry alone.** Its regex classifies only transport-class stderr and
  does not retry an answer-class failure or a parse failure; the cleanup read has no retry of its own and the seam
  budget is the tracker's, not this read's (a failure that is not transport-class is passed straight through).
- **Retry inside `cmd_prune_landed`.** The read is the seam `loop_open_pull_request_heads`; a second copy of the
  retry loop in the sweep would diverge from the read's own failure rule and leave another caller without it.
- **Reuse `LOOP_RETRY_MAX` / `LOOP_RETRY_DELAYS`.** Those are the run's per-item-restart budget with 30/120/300 s
  delays, spent once per transient class by `run.sh`; spending them at a run's-end cleanup read would delay the
  sweep by minutes and couple two unrelated budgets.

## Blast radius

`tools/loop/lib.sh` (the read), `tools/loop/loop.conf` (two keys), `tools/loop/worktree.sh` unchanged output,
`tools/loop/layout.tsv` (raised `lib.sh` to 1550, `tests/cases/worktree.sh` to 1435, `tests/loop-case-index.sh`
to 853), the case in `tools/loop/tests/cases/worktree.sh` and its arm in `tools/loop/tests/loop-case-index.sh`,
the existing `run-4.sh` read-fail case's zero-delay override, the mutation records in
`tools/loop/tests/loop-mutations.sh`, `guidelines/Backlog.recipes.md` section 7d and the delta spec. The sweep's
refusal to delete a ref when the read fails, `--apply` gating, the lease and the local arm are unchanged.

## Rollback

Revert the diff; the read returns to one attempt and the sweep keeps every remote ref on a failed read as before.
