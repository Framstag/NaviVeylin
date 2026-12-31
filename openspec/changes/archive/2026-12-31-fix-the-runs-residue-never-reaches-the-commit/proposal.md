# The run's own residue never reaches the item's commit

## Why

**Observed** — 39 paths the run's own children left behind are tracked at the repository root: 15 root dot-scratch
dumps (`.one-case.out`, `.s44.txt`, `.shard-run-*.out`, `.shard3-*.txt`, …), the 23-file root `evidence/` tree, and
`gate-run.log`. No tracked file outside them and the archived change history reads any of them as evidence.

**Root cause** — `tools/loop/worktree.sh:628` runs `gitw add -A -- . ':(exclude)openspec/changes/archive'` and
`tools/loop/worktree.sh:657` runs `gitw add -A`: `cmd_end_item` stages the whole worktree, so any untracked path a
child left behind is committed into the item's branch. `cmd_commit_interrupted` stages the same way at
`tools/loop/worktree.sh:603`. The run already treats exactly these shapes as its own residue at *start* —
`run#theRunsOwnResidueIsQuarantinedAndTheStartGoesOn` and `loop_is_project_residue`
(`tools/loop/lib.sh:341`) — and no staging path applies that reading.

**Second defect found while measuring the deletion** — `tools/check-gate-coverage.sh:102` iterates `git ls-files`, so
the paths a deletion removes are printed `LOOP-GATE-COVERAGE-UNNAMED` until the run commits the deletion, which happens
*after* the gate: measured on this tree with the allowlist rows removed and the 39 files deleted but not yet committed,
`LOOP-GATE-COVERAGE: tracked=19781 named=19579 allowlisted=163 unnamed=39`, exit 1. A change that removes a file is
therefore refused by its own gate, which is why #1816 allowlisted the residue instead of deleting it.

**Red tests** — run on base `1dc249e12dc8d7863a7bd9a01937b012938222a9` with
`bash tools/loop/tests/loop-selftest.sh --case <name>`:

- `worktree#endItemLeavesTheRunsOwnResidueOutOfItsCommits` — JUnit `tests=1 failures=1` (2026-12-31T12:52Z, log
  `evidence/red-worktree.log`): `the item's commit carries no root scratch dump: expected '0', got '1'`.
- `gate#theAllowlistHidesNoRootResidue` — JUnit `tests=1 failures=1` (2026-12-31T12:49Z, log
  `evidence/red-gate.log`): `no family row allowlists the repository root's evidence tree: expected '0', got '1'`.

**Owning capability** `agent-issue-loop`; **owning guideline** `guidelines/Backlog.recipes.md` section 7d "Refusals,
records and the landing" (the census's own rule is that guideline's section 7c, which the deletion reading also serves).

LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

surface: 3 staging sites over 1 file, 39 deleted paths, 2 cases added and 1 rewritten — `./tools/look.sh 'gitw add -A'`
prints `LOOK: 3 matches in 1 files`, and `./tools/look.sh 'LOOP_PROJECT_RESIDUE_PATTERNS|loop_is_project_residue'`
prints `LOOK: 10 matches in 6 files`.

## What changes

1. Delete the 39 tracked root residue paths. Nothing reads them: each is a child's scratch dump, a JUnit copy or a gate
   log, and the per-change evidence a closure cites stays under `openspec/changes/**/evidence/`.
2. Narrow `tools/gate-coverage-allow.txt`: the `evidence/**` family row becomes `openspec/changes/*/evidence/*`, and
   the 16 exact rows for the root scratch names and `gate-run.log` go. The census is then the enforcement point — a
   tracked root scratch path is unnamed and red.
3. `tools/loop/worktree.sh`: `quarantine_item_residue` moves the run's own residue out of the item's tree before either
   staging path adds it, using the start's own reading (`loop_is_project_residue`), and names each path it moved.
4. `tools/loop/loop.conf`: `LOOP_PROJECT_RESIDUE_PATTERNS` gains `evidence`, `evidence/*` and `gate-run.log`, so a
   re-created root `evidence/` tree or gate log is residue at start and at staging.
5. `tools/check-gate-coverage.sh`: a tracked path the tree no longer holds is a deletion and owes no step.

## Impact

`tools/loop/**` (one function, three call sites, one profile value), `tools/gate-coverage-allow.txt`,
`tools/check-gate-coverage.sh`, the tracked set (39 fewer paths), and two case files plus the case index. No capability
shrinks: `agent-issue-loop` gains one requirement and two clauses.
