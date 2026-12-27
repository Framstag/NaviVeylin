# Design — end-item lands an item whose branch does not carry the change it names

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Root cause

`cmd_end_item` (`tools/loop/worktree.sh:542-570`) commits whatever `git add -A` stages and returns success without
checking that the branch carries the change the item names. An item's prepared change named by
`<family>/<change>` is recorded in `.changeCopies["<issue>"].change` by `start-item`
(`tools/loop/worktree.sh:278-292`), but when the change is gitignored (`openspec/changes/*/`) `git add -A` never adds
it, and `end-item` still returns success. `delivery_commit` (`tools/loop/worktree-arm.sh:269-278`) then reads only the
archives the branch diff carries, so a branch holding no plan lands as if it held one.

## The single fix

- Add `change_on_branch <change>` beside `copy_named_change` in `tools/loop/worktree.sh`: it reads
  `gitw ls-tree -r --name-only HEAD -- "$family"` and returns 0 when the tree carries the live directory
  `<family>/<change>/` or its archived twin `<family>/archive/*-<change>/`, using the profile's
  `LOOP_CHANGE_SOURCE_DIR` as the family.
- In `cmd_end_item`, after the two commits, read `.changeCopies["<issue>"].change` from the loop state and, when it
  is non-empty and `change_on_branch` fails, print
  `LOOP-CHANGE-MISSING: the branch carries no <family>/<change> and no archived copy of it — the item is blocked, not
  landed` and return 1.
- Make the run read a refused `end-item` as blocked whether or not the fix commit moved HEAD: the existing
  `commit_refused` arm in `tools/loop/run.sh` currently sits inside `[ "$head_now" = "$base" ]`, so a partial commit
  before the refusal would otherwise fall through to landing. The refusal's own line travels into the item's note.

Alternatives eliminated by the evidence:

- relaxing the guard to accept any archived change is eliminated by the item's symptom — the branch must carry the
  change the item names, not a different worker-created one;
- checking only the live directory is eliminated because `end-item` commits after the worker archived the change;
- checking before the commits is eliminated because a live change on the branch is one `end-item`'s own first commit
  carries;
- reading `.current.change` instead of `.changeCopies` is eliminated because `.current.change` is the class-derived
  hint (`fix-<slug>`/`add-<slug>`), while a prepared change's authoritative name is the one the run copied and
  recorded in `.changeCopies`.

## Blast radius

- `tools/loop/worktree.sh` — one function and one guard in `cmd_end_item`.
- `tools/loop/run.sh` — the `commit_refused` arm blocks a refusal even when the fix commit moved HEAD.
- `tools/loop/layout.tsv` — `worktree.sh` and `run.sh` bounds and `change_on_branch` ownership.
- `tools/loop/tests/loop-cases.sh` — `tier_b_change` commits the prepared change at creation, per the recorded
  decision on #1393, so `clean#` and the other tier-B cases carry the change their branch names.
- `guidelines/Backlog.recipes.md` section 7d — one paragraph stating the refusal.
- `openspec/specs/agent-issue-loop/spec.md` — one added requirement through the delta.

Rollback: delete `change_on_branch`, the guard block in `cmd_end_item`, the `commit_refused` condition change, the
fixture commit, the guideline paragraph, and the layout bound increase.
