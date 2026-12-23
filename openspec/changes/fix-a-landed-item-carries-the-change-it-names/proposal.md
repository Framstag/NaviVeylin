# Proposal — a landed item carries the change it names

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Root cause.** `tools/loop/worktree.sh:551` (`cmd_end_item`) commits the fix and the archive with `git add -A`
(`tools/loop/worktree.sh:564`, `:575`) and returns success at `tools/loop/worktree.sh:598` without checking that the
branch carries the change the item names. The change is gitignored while live (`.gitignore:82`), so a run whose
worker archived no copy of it — or archived another one — produces a branch with no plan, and `delivery_commit`
(`tools/loop/worktree-arm.sh:269`) reads the archive back and lets the item land as if it held one (issue #1452).

**Evidence, verified against the tree (issue #1452).** The red case `run#anItemWhoseChangeTheBranchLacksIsNotLanded`
fails with the guard absent: `an item whose branch carries no copy of its change is blocked, not landed: expected
'blocked', got 'done'` — XML `tests="1" failures="1"` (`2026-12-18T16:54:52Z`), `evidence/red-on-HEAD.log` and
`evidence/red-on-HEAD.xml`. Without the guard the run opens a change request for #31 and closes the item although
neither `openspec/changes/add-prepared-change/` nor an archived copy of it is on the branch.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` §"A change the item names is handed
to its worktree" (`:3508`) owns the change-copy contract; `guidelines/Backlog.recipes.md` §7d "Refusals, records and
the landing" carries the landing paragraph this change adds.

**Surface counted before the plan.** `tools/look.sh 'change_on_branch' --path tools/loop` prints 1 match in one
file after the fix, against 0 before it. One production file (`tools/loop/worktree.sh`), its case and the fixture
teaching clean# needs.

## What changes

- `tools/loop/worktree.sh` — `change_on_branch` accepts the change as a live directory under the change family or
  as an archived copy (the profile's archive prefix stripped by `loop_change_path`); `cmd_end_item` refuses with
  `LOOP-CHANGE-MISSING` naming the family and change when neither is on the branch, and returns the branch to the
  head the item started at so the run reads a refused commit and records the item blocked.
- `tools/loop/tests/cases/run-9.sh`, `tools/loop/tests/loop-case-index.sh` — the case and its row and arm.
- `tools/loop/tests/loop-cases.sh` — `tier_b_change` commits the prepared change at creation, as the recorded
  decision on #1393 asks, so clean# lands the item its source was prepared for.
- `tools/loop/tests/loop-mutations.sh` — mutation record 1452.1.
- `tools/loop/layout.tsv`, `tools/loop/shared.tsv` — restated bounds and the two shared readers.
- `guidelines/Backlog.recipes.md` §7d — the paragraph stating the branch carries the plan.
- `openspec/specs/agent-issue-loop/spec.md` (via this change's delta) — the requirement and its scenarios.

Additive to the loop's contract; rollback is reverting the change's commit, which removes the guard and the
refusal.

## Impact

`tools/loop/**` and the one guideline paragraph; no Android, native, build or device surface is touched. The loop
self-test (`tools/loop/tests/loop-selftest.sh`) is the gate.
