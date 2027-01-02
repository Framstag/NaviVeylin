# Tasks — a boundary does not re-plan an item in flight

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7d for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-9.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `run#aBoundaryDoesNotReplanAnItemInFlight`: queue pass one offers #21 and #22, the run starts #21 so its
      `.live[]` row carries a lock, a later pass offers both again, and the case asserts `.queue` holds only #22.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#aBoundaryDoesNotReplanAnItemInFlight'` fails on
      the base with `expected '22', got '21,22'` — `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`
      (`tests="1" failures="1"`, `2027-01-02T19:49:30Z`).
- [x] 1.2 Revert-check: the mutation `1511.2` in `tools/loop/tests/loop-mutations.sh` fails 1.1 and restores green —
      `evidence/mutation-1511-2.log`.

## 2. The fix

- [x] 2.1 `tools/loop/state-queue.sh` `cmd_queue`: the exclusion set is `.items[].issue` plus the issues of active
      `.live[]` rows (`lock != null`); one `loop_note` line per refused in-flight issue.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#aBoundaryDoesNotReplanAnItemInFlight'` passes —
      `evidence/after-change.log`, `evidence/after-change.xml` (`tests="1" failures="0"`, `2027-01-02T19:49:39Z`).

## 3. Documents

- [x] 3.1 `guidelines/Backlog.recipes.md` section 7d — one paragraph beside the #1472/#1488 boundary paragraphs.
- [x] 3.2 `tools/loop/layout.tsv` — raise the `state-queue.sh` and `tests/cases/run-9.sh` bounds for the lines added.
- [x] 3.3 `openspec validate fix-a-boundary-does-not-replan-an-item-in-flight --strict` passes.

## 4. Evidence

- [x] 4.1 `evidence/` — red-on-HEAD, the case green, the mutation, the measure and the structural checks.
