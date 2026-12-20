# agent-issue-loop — deltas

## ADDED Requirements

### Requirement: The boundary rebases a standing request from the head the forge holds

The boundary's rebase of a conflicting standing request SHALL take the branch head the remote holds as its source,
not a local ref that may carry an unpublished rewrite, and when the run was asked to publish SHALL publish the
rebased head back to the remote so the request stops conflicting on the forge.

#### Scenario: A local rewrite the remote never received is not published

- **WHEN** a standing request reads `CONFLICTING`, the base moved under it, and the local branch carries a commit
  the remote does not hold
- **THEN** the boundary rebases the remote's head onto the moved base, publishes that head when the run was asked
  to publish, and the remote log does not carry the local rewrite
- **Case**: `run#aConflictingStandingRequestIsRebasedAtTheBoundary`

### Requirement: A declaration conflict during a rebase is resolved inside the worktree

When `rebase-onto` meets a conflict confined to `tools/loop/layout.tsv`, `openspec/specs/*/spec.md` or
`tools/loop/tests/**`, it SHALL resolve the conflict by the written rule inside the worktree and SHALL leave the
caller's project tree untouched: a `layout.tsv` row keeps the larger bound of the two sides and the branch's row
set, and a declaration file keeps the union of both sides' appended lines. Any other path SHALL still refuse the
resolution and leave the branch exactly as it stood.

#### Scenario: A declaration conflict is resolved in the worktree

- **WHEN** a branch and the moved base both changed `tools/loop/layout.tsv` and appended a requirement to an
  `openspec/specs/*/spec.md` file
- **THEN** `rebase-onto` succeeds, the rebased branch carries the larger bound with the branch's rows and both
  appended requirements with no conflict markers, and the caller's project tree is unchanged
- **Case**: `run#aDeclarationConflictIsRebasedInTheWorktree`
