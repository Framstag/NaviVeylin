# Tasks — the run's own residue never reaches the item's commit

## 1. Red cases (Phase A)

- [x] `worktree#endItemLeavesTheRunsOwnResidueOutOfItsCommits` in `tools/loop/tests/cases/worktree.sh`, its row in that
  file's `loop_shell_cases()` and its arm in `tools/loop/tests/loop-case-index.sh`. Red on base `1dc249e12`:
  `the item's commit carries no root scratch dump: expected '0', got '1'` — `tests=1 failures=1`, log
  `evidence/red-worktree.log`.
- [x] `gate#theAllowlistHidesNoRootResidue` in `tools/loop/tests/cases/gate.sh`, its row and arm likewise. Red on
  `1dc249e12`: `no family row allowlists the repository root's evidence tree: expected '0', got '1'` — `tests=1
  failures=1`, log `evidence/red-gate.log`.
- [x] `driver#everyCaseDeclaresTheFilesItCanReach` green for both declarations (the plan's first line, issue #792).

## 2. The staging reading

- [x] `quarantine_item_residue` in `tools/loop/worktree.sh`, called before `gitw add -A` in `cmd_commit_interrupted` and
  before the first `gitw add -A` in `cmd_end_item`. Verified by the case above, green: `tests=1 failures=0`, log
  `evidence/green-worktree.log`.
- [x] `LOOP_PROJECT_RESIDUE_PATTERNS` gains `evidence evidence/* gate-run.log` (`tools/loop/loop.conf`). Verified by the
  same case: the root `evidence/` file and `gate-run.log` are quarantined too.

## 3. The tracked set

- [x] Delete the 39 root residue paths. Verified: `git status --porcelain` reports exactly 39 deletions, and
  `tools/check-gate-coverage.sh` is green with the 16 rows gone.
- [x] Narrow `tools/gate-coverage-allow.txt`: `evidence/**` → `openspec/changes/*/evidence/*`; drop the 15 dot-scratch
  rows and the `gate-run.log` row. Verified by `gate#theAllowlistHidesNoRootResidue` (green) and by the census:
  `LOOP-GATE-COVERAGE: tracked=19742 named=19579 allowlisted=163 unnamed=0`.

## 4. The deletion reading the census owed

- [x] `tools/check-gate-coverage.sh` skips a tracked path the tree no longer holds. Without it the deletion above is
  red (`unnamed=39`, exit 1, measured before the line was added). Verified by the extended
  `gate#aPathNoGlobNamesIsRedNotGreen` (green, log `evidence/green-census.log`), whose new block removes a tracked file
  from its throwaway tree and asserts `tracked=0`, no `LOOP-GATE-COVERAGE-UNNAMED`, exit 0.

## 5. Falsification

Each guard's mutation was applied, the named case confirmed red, the file restored and the case green again; the runs
are in `evidence/`. None of the three is carried as a record of `tools/loop/tests/loop-mutations.sh`:

- `1823.1` — the quarantine reading (`local line path probe dir` → `return 0;`), `worktree#endItemLeavesTheRunsOwn
  ResidueOutOfItsCommits` red, restored byte-identical (`evidence/mutations.log`).
- `1823.2` — the allowlist row (`openspec/changes/*/evidence/*` → `evidence/**`), `gate#theAllowlistHidesNoRootResidue`
  red, restored byte-identical (`evidence/mut-1823.2.log`). Not recordable: `loop-mutations.sh:2233` resolves every
  record under `tools/loop/`, and this subject is `tools/gate-coverage-allow.txt`.
- `1823.3` — the census deletion reading (`[ -e "$root/$path" ] || continue` → `true`),
  `gate#aPathNoGlobNamesIsRedNotGreen` red, restored byte-identical (`evidence/mut-1823.3.log`). Same reason it cannot be
  a record.

NOTE for the reviewer: `bash tools/loop/tests/loop-mutations-selftest.sh` is red at base `1dc249e12` — its `stays-green`
probe is `report#headerAndTableShape`, which fails on a fixture run that finds no eligible item (reproduced in a clone
at the base commit, `evidence/base-report-case-red.log`). That is why no record was added to the versioned set: adding one
selects that step for this item's gate, and a red step it did not cause would block the item. The guard is nonetheless
falsified above by the run beside it.

## 6. Bookkeeping

- [x] `tools/loop/layout.tsv` rows raised with their reason: `worktree.sh` 1 684 → 1 686, `tests/cases/worktree.sh`
  1 462 → 1 496, `tests/cases/gate.sh` 2 611 → 2 645.
- [x] `bash tools/loop/evidence-check.sh openspec/changes/fix-the-runs-residue-never-reaches-the-commit --root .` green.
- [x] The change classified in `tools/feature-list/specs.json`.
- [x] `openspec archive --yes`, and the delta merged into `openspec/specs/agent-issue-loop/spec.md`.
