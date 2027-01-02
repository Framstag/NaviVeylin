## ADDED Requirements

### Requirement: A rebase resolves a declaration conflict by its written rule

A rebase SHALL resolve a conflict in a declaration file the engine carries a rule for by that rule, and SHALL
write the fixed rows to the worktree's conflicted path. A `tools/loop/layout.tsv` row SHALL be merged **per
column**: the bound the larger of the two sides' numbers, and the `owns` cell the union of both sides' names, sorted
and deduplicated. A union that would hand one function to two files SHALL refuse the resolution.

#### Scenario: A declaration row is merged per column on the replayed tree

- **WHEN** the base adds an owner to a `tools/loop/layout.tsv` row and the branch raises that same row's bound, and
  separately a union of the two sides' owners would hand one function to two files
- **THEN** the rebased row carries both the base's owner and the branch's raised bound, sorted and deduplicated, the
  table is committed in the worktree the rebase ran in, and the double-claiming union is refused so the branch is
  left as it stood
- **Case**: `worktree#theBranchIsRebasedOntoTheBaseBeforeItIsPublished`
