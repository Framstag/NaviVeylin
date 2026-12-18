# Tasks — a stale branch is a row

## 1. The reader

- [x] 1.1 `tools/sensors/conditions/stale-branch.sh` reads `git for-each-ref` over the kept branches: head date, name,
      the item number it carries, the tracker's state for that item, and `loop_unlanded_commits` for its patch.
- [x] 1.2 A branch with no parseable item number is a row naming that fact.
- [x] 1.3 The sensor never deletes or rewrites a branch.
- [x] 1.4 An unread tracker is reported as unread, not guessed.

## 2. The row

- [x] 2.1 `tools/sensors/sensors.json` gains the row: fingerprint `branch`, lifecycle `file`, class `improvement`,
      category `build-and-harness`, and the age bound with its measurement in its own `why`.
- [x] 2.2 A row whose branch is gone or whose patch the base carries closes at the next iteration, naming the reading.

## 3. The cases

- [x] 3.1 `sensors#aKeptBranchPastTheBoundIsARow`.
- [x] 3.2 `sensors#aLandedBranchClosesItsRow`.
- [x] 3.3 `sensors#aBranchNamingNoItemIsFiledAsUnattributed`.
- [x] 3.4 A dry run over today's repository, its row count recorded in the archive's `evidence/`.

## 4. Documents

- [x] 4.1 `guidelines/BacklogTooling.md` §9's row table names the condition and its closure rule.
- [x] 4.2 `openspec validate a-stale-branch-is-a-row --strict` passes.
