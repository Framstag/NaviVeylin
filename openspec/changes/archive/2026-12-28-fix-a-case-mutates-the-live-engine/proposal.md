# Proposal: fix-a-case-mutates-the-live-engine

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7c

## Why

**Root cause.** `mutation#aSetOverItsBudgetIsRefused` (`tools/loop/tests/cases/mutation.sh:50`) ran
`tools/loop/tests/loop-mutations.sh` in apply mode with `--engine "$LOOP_ENGINE"` and no `--check`, and
`apply_mutation` is `sed -i` on the file the record names — so the case rewrote the live
`tools/loop/state.sh` while the suite's pool ran its siblings, and a sibling that read or executed that file
in the window saw it torn (issue #1504). Alone each name passed; in the pool the failing set was whichever
case landed in the window.

**Evidence** ⊨:

- Revert-check: restoring `--engine "$LOOP_ENGINE"` at `tools/loop/tests/cases/mutation.sh:50` makes
  `mutation#theLiveEngineIsNeverTheTarget` answer
  `FAIL … a case aims the mutation harness at the live engine without --check …`; the fix restores it green
  (`evidence/red-on-HEAD.log`, `evidence/after-restore.log`).
- Surface census: `tools/look.sh 'aSetOverItsBudgetIsRefused'` → `LOOK: 35 matches in 27 files`; the engine
  sites are `tools/loop/tests/cases/mutation.sh` (2) and `tools/loop/tests/loop-case-index.sh` (1).

surface: 35 matches in 27 files, 1 case added, 1 index arm — tools/look.sh 'aSetOverItsBudgetIsRefused'

## What Changes

- `tools/loop/tests/cases/mutation.sh` — the mutation case copies the engine into its own scratch tree
  (`cp -a "$LOOP_ENGINE" "$engine"`, `tools/loop/tests/cases/mutation.sh:47`) and points the harness at the
  copy, never `$LOOP_ENGINE`, so applying a record cannot tear a file a sibling reads.
- `tools/loop/tests/cases/mutation.sh` and `tools/loop/tests/loop-case-index.sh` — a new case
  `mutation#theLiveEngineIsNeverTheTarget` reddens when any case file aims the harness at the live engine
  without `--check`.
- `tools/loop/layout.tsv` — the two rows' bounds move with `tools/gen-layout-table.sh`.
