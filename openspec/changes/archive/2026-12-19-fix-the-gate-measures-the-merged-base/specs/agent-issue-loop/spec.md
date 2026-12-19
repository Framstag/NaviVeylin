## ADDED Requirements

### Requirement: A structural check is measured over the merge the request will build

The gate SHALL measure a structural step — one whose subject is two files compared — over a trial merge of the base
branch's current commit into a throwaway copy of the item worktree, name those commands in
`LOOP_GATE_MERGED_STEPS` as `;`-separated commands, report `LOOP-GATE-MERGE: <command>` before measuring one, run it
in the merged copy, and discard the copy before exit so no trial worktree is left behind.

#### Scenario: A structural check that is green on the item tree is red over the moved base

- **WHEN** the item's worktree is green and the base branch has moved a file the structural check compares with
  another file
- **THEN** the gate measures the profile's merged step over a trial merge that carries the moved base, reports
  `LOOP-GATE-MERGE: <command>` and the failing case the merged tree fails on, exits red, and leaves no merged worktree
  behind
- **Case**: `gate#aStructuralCheckMeasuresTheMergeWithTheMovedBase`
