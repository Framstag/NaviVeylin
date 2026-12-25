# Design — the branch carries the item's plan before it lands

## Root cause

`cmd_end_item` commits whatever the tree holds and succeeds. Unless the branch carries the change the item names —
either live under the change family or archived under `<family>/archive/*-<change>/` — the branch's commits hold no
plan of that name, and the run closes an item whose plan exists nowhere on the branch.

## The single fix

`change_on_branch` reads the change family's paths on HEAD through `git ls-tree` and normalises each with
`loop_change_path`, so `openspec/changes/<name>/...` and `openspec/changes/archive/<date>-<name>/...` answer for the
same name under the profile's archive prefix. `cmd_end_item` reads the change name the run recorded for the item
(`.changeCopies[<issue>].change`) and, after its commits, refuses a branch on which neither shape appears:
`LOOP-CHANGE-MISSING` names the family and the change and `end-item` returns 1. `run.sh` reads the refused commit
(`commit_refused=1`) before its `head_now = base` arm, so the refusal is classified `blocked` with its reason even
when the fix commit moved HEAD, and no request is opened. A successful `end-item` is unchanged.

## Blast radius

`tools/loop/worktree.sh` and `tools/loop/run.sh` in production: the new helper and one refusal block in
`cmd_end_item`, and one reordered arm in `run.sh`'s classification. The tests change `run-9.sh` (the case),
`loop-case-index.sh` (its row and arm), `loop-mutations.sh` (record 1452.1 and 892.1 realigned to the new bound),
`layout.tsv` and `shared.tsv`. `guidelines/Backlog.recipes.md` "Refusals, records and the landing" gains the paragraph and `agent-issue-loop` gains
the requirement. `loop-cases.sh` is unchanged; no other script reads `change_on_branch`.

## Alternatives eliminated

- **Checking before the commits** was rejected: the archived twin is only staged by `end-item`'s second commit, so a
  check before the commits would refuse every normally-archived item.
- **Relaxing the guard to accept the worker's report name instead of the recorded change** was rejected: the fixture
  archived `fix-demo` while the item named `add-prepared-change`, which is the mismatch the guard exists to expose;
  the recorded decision on #1393 is to keep the guard.
- **Teaching the fixture to commit the prepared change at creation** was rejected after reproducing
  `clean#aConsumedChangeIsReported` with `run.sh`'s streams kept (`evidence/reproduction-clean.log`): with the
  fixture unchanged the item lands and the guard passes (its first commit carries the copied change), while a
  pre-committed change makes `end-item` remove the source (issue #1455) and clean# finds no source to report.
- **Resetting HEAD back on refusal** was rejected: the run's `commit_refused` arm records the refusal `blocked`
  whether or not the first commit moved HEAD, so the guard needs no destructive reset and keeps the child's work
  staged.
