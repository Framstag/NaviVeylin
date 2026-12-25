# Design — a merged standing request closes its item at the boundary

## Root cause

One mechanism: the item boundary's standing-request pass (`land_clean_requests`,
`tools/loop/close-arm.sh:280-313` on base `55cc9b694eceb1fb6399a52f5ed6e0e78bc8ae8b`) lists only the owner's
`OPEN` requests (`gh pr list` with no state filter, then `.state == "OPEN"` at lines 298 and 309), and the only other
way the run closes an item without a fresh child — `adopt_finished_attempt` (`tools/loop/leftovers.sh:23`) — needs a
kept local branch to adopt. A request the forge merged outside the run answers `MERGED` and its branch is gone from
the local set, so nothing reads it back against the item its branch names and the item stays open and eligible.

## The single fix

In `tools/loop/close-arm.sh`'s `land_clean_requests`, after the open-request pass:

- list the owner's merged requests with `gh pr list --state merged --limit 100 --json
  number,state,headRefName,mergeCommit,author`;
- for each entry that reads `MERGED`, belongs to the forge login the pass already resolved, and carries a non-empty
  `mergeCommit.oid`, derive the item number from its branch name as the pass already does for open requests;
- read the item with `gh issue view <issue> --json state --jq .state` and skip anything that is not `OPEN`;
- fetch the base branch into its remote-tracking ref the way `forge_merge_landing` does
  (`git fetch origin +refs/heads/<base>:refs/remotes/origin/<base>`), require the merge commit to be an ancestor of
  that base (`git merge-base --is-ancestor <commit> origin/<base>`), and fast-forward the main worktree to the
  fetched base before writing the closure — the same base advance the forge landing performs;
- close the item through `loop_labels close <issue> --reason "the forge merged the item's request outside the run"
  --evidence "request #<number> merged as <commit> on <branch>" --landed <commit>` — the closure shape the local
  landing uses, so `loop_labels`' `loop_landed_on_base` check answers both and `--may-close no` is honoured — and
  record `loop_state step A --name landing-merged --status ok`.

A request that is merely `OPEN`, another author's request, a merged request for an already closed item, and a merged
request whose commit the base does not carry all close nothing.

## Alternatives the evidence eliminated

- **Reusing `adopt_finished_attempt`:** it merges a kept local branch onto the base; a forge-merged request has no
  local branch left to adopt.
- **Closing on a request merely opened (state `OPEN`):** the item's work is not on the base yet; the close would
  claim a fix the tree lacks and `loop_labels close --landed` would refuse it.
- **Closing on the forge's word alone without the ancestry check:** the merge commit might not be on this tree's
  base (an un-fetched or unrelated merge); the closure's claim is that the base carries the fix, so the check runs
  before the write, exactly as issue #1670 made the adoption do.

## Blast radius

`tools/loop/close-arm.sh` (the merged block inside `land_clean_requests`), `tools/loop/layout.tsv` (bounds for
`close-arm.sh`, `tests/cases/land.sh` and `tests/loop-case-index.sh`), the two test files, one mutation row in
`tools/loop/tests/loop-mutations.sh`, one paragraph in `guidelines/Backlog.recipes.md`'s "Refusals, records and the
landing" section, one requirement in
`openspec/specs/agent-issue-loop/spec.md` through this change's delta, and the existing classification of
`agent-issue-loop` in `tools/feature-list/specs.json` (no new entry: the capability is already named). No compiled
file is touched.

Rollback is the revert of the single commit; removing the merged-request block from `land_clean_requests` restores
the base behaviour with no state written on any item.

## Open decisions

none
