# Design — the branch carries the item's plan before it lands

## Root cause

`cmd_end_item` commits whatever the tree holds and succeeds. The item's change is gitignored while live
(`.gitignore:82`), so unless the worker archived it into `openspec/changes/archive/<date>-<name>/` the branch's two
commits carry no copy of the change the item names, and the run closes an item whose plan exists nowhere on the
branch.

## The single fix

`change_on_branch` reads the change family's paths on HEAD through `git ls-tree` and normalises each with
`loop_change_path`, so `openspec/changes/<name>/...` and `openspec/changes/archive/<date>-<name>/...` answer for the
same name under the profile's archive prefix. `cmd_end_item` reads the change name the run recorded for the item
(`.changeCopies[<issue>].change`) and, after its commits, refuses a branch on which neither shape appears:
`LOOP-CHANGE-MISSING` names the family and the change, and the branch is reset back to the commit the item started
at (`git reset --soft`) so the run reads a refused commit, classifies the item `blocked` with that refusal and
opens no change request. A successful `end-item` is unchanged.

## Blast radius

`tools/loop/worktree.sh` alone in production: the new helper and one refusal block in `cmd_end_item`. The tests
change `run-9.sh` (the case), `loop-case-index.sh` (its row and arm), `loop-cases.sh` (`tier_b_change` commits the
prepared change at creation, the recorded decision on #1393, because clean# prepares an item whose plan must be on
the branch), `loop-mutations.sh` (record 1452.1), `layout.tsv` and `shared.tsv`. `guidelines/Backlog.recipes.md` §7d
gains the paragraph and `agent-issue-loop` the requirement. No other script reads `change_on_branch`.

## Alternatives eliminated

- **Checking before the commits** was rejected: the archived twin is only staged by `end-item`'s second commit, so a
  check before the commits would refuse every normally-archived item.
- **Relaxing the guard to accept the worker's report name instead of the recorded change** was rejected: the fixture
  archived `fix-demo` while the item named `add-prepared-change`, which is the mismatch the guard exists to expose;
  the recorded decision on #1393 is to keep the guard and teach the fixture.
- **Leaving HEAD advanced on refusal** was rejected: the run reads an advanced head as a committed item and closes
  it, so the refusal has to leave the branch where the item started for the run to record it blocked.
