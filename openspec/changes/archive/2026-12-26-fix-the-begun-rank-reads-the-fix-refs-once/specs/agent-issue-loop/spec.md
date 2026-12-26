# agent-issue-loop — deltas

## ADDED Requirements

### Requirement: The pre-screen reads the item branch refs once per pass

The pre-screen SHALL read the `fix/issue-*` ref namespace once per pass and answer every branch question — the
previous-attempt sensor (`previous_attempt_branch_of`) and the begun-work rank (`begun_branch_of`) — from that
one read, so a queue of N candidates spawns one `git for-each-ref` and not one per candidate. The begun-work
rank SHALL still ask `worktree.sh branch-state` once per branch it examines; it SHALL NOT repeat the ref read
per candidate.

#### Scenario: A queue of candidates costs one ref read

- **WHEN** the pre-screen ranks a queue in which candidates carry kept `fix/issue-*` branches
- **THEN** git is asked `for-each-ref` over `refs/heads/fix/issue-*` exactly once for the whole pass
- **AND** no per-candidate `for-each-ref` over `refs/heads/fix/issue-N-*` is made
- **Case**: `prescreen#theBegunRankCostsOneReadPerCandidate`
