# Proposal — a landed item carries the change it names

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Root cause.** `cmd_end_item` (`tools/loop/worktree.sh:593`) commits the fix (`:602`) and the archive (`:631`) with
`git add -A` and returns success at `tools/loop/worktree.sh:653` without checking that the branch carries the change
the item names. A run whose worker left no copy of the named change — or archived another one — produces a branch
with no plan, and `delivery_commit` (`tools/loop/worktree-arm.sh:322`) reads the archive back and lets the item land
as if it held one (issue #1452).

**Evidence, verified against the tree (issue #1452).** The red case `run#anItemWhoseChangeTheBranchLacksIsNotLanded`
fails with the guard absent: `an item whose branch lacks its change is blocked, not landed: … expected 'blocked',
got 'done'` — XML `tests="1" failures="1"`, `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`. Without the
guard the run lands #31 although neither `openspec/changes/add-prepared-change/` nor an archived copy of it is on the
branch.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` §"A change the item names is handed
to its worktree" (`:3544`) owns the change-copy contract; `guidelines/Backlog.recipes.md` ("Refusals, records
and the landing", `:1466`) carries the landing paragraph this change adds.

**Surface counted before the plan.** `tools/look.sh 'change_on_branch' --path tools/loop` prints 4 matches in 3
files after the fix (the helper and its call in `worktree.sh`, the layout row and the mutation record), against none
before it. One production file carries the logic (`tools/loop/worktree.sh`), its run reading is in `run.sh`, and the
tests are its case, its row and arm, and the mutation record.

## What changes

- `tools/loop/worktree.sh` — `change_on_branch` accepts the change as a live directory under the change family or
  as an archived copy (the profile's archive prefix stripped by `loop_change_path`); `cmd_end_item` reads the change
  name the run recorded for the item and, after its commits, refuses a branch carrying neither with
  `LOOP-CHANGE-MISSING` naming the family and the change, returning non-zero.
- `tools/loop/run.sh` — the classification reads `commit_refused` before `head_now = base`, so a refused `end-item`
  is recorded `blocked` with its refusal whether or not its first commit moved HEAD, and opens no request.
- `tools/loop/tests/cases/run-9.sh`, `tools/loop/tests/loop-case-index.sh` — the case and its row and arm: a branch
  lacking both shapes is blocked with `LOOP-CHANGE-MISSING` and opens no request, and a branch carrying the archived
  twin is accepted and committed by `end-item`.
- `tools/loop/tests/loop-mutations.sh` — mutation record 1452.1 for the refused branch, and 892.1 realigned to the
  new `run.sh` bound.
- `tools/loop/layout.tsv`, `tools/loop/shared.tsv` — restated bounds, the new `change_on_branch` owner and the two
  shared readers.
- `guidelines/Backlog.recipes.md` "Refusals, records and the landing" — the paragraph stating the branch carries the plan.
- `openspec/specs/agent-issue-loop/spec.md` (via this change's delta) — the requirement and its two scenarios.

The fixture is unchanged: reproduced `clean#aConsumedChangeIsReported` with `run.sh`'s streams kept
(`evidence/reproduction-clean.log`), the item lands and clean# stays green with the guard; teaching `tier_b_change`
to pre-commit the change instead let `end-item` remove the source (issue #1455) and broke clean#, so the recorded
decision on #1393 resolved to no fixture change.

Additive to the loop's contract; rollback is reverting the change's commit, which removes the guard and the refusal.

## Impact

`tools/loop/**` and the one guideline paragraph; no Android, native, build or device surface is touched. The loop
self-test (`tools/loop/tests/loop-selftest.sh`) is the gate.
