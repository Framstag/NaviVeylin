# Proposal — end-item lands an item whose branch does not carry the change it names

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Root cause.** `cmd_end_item` (`tools/loop/worktree.sh:542-570`) stages the whole tree with `git add -A`
(`tools/loop/worktree.sh:551`, `tools/loop/worktree.sh:562`), commits up to two commits, and returns success without
checking that the branch carries the change the item names. A change the ignored `openspec/changes/*/` policy leaves
untracked is therefore never in `end-item`'s commits, and a branch carrying no plan can land as if it held one:
`delivery_commit` (`tools/loop/worktree-arm.sh:269-278`) reads the archive back only after `end-item` returns success,
and the run reads whatever archived change the diff carries.

**Evidence, verified against the tree (issue #1452).** On base `f932237ff39b977ad4a6d264ee737639b4c712ff` the red case
`run#anItemWhoseChangeTheBranchLacksIsNotLanded` fails because the item is not recorded blocked when its branch lacks
the prepared change `openspec/changes/add-prepared-change`; XML `tests="1" failures="1"` at
`2026-12-20T13:44:50Z` (`evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`). The prepared change is recorded in
`.changeCopies["31"].change` (`tools/loop/worktree.sh:278-292`), staged by `end-item` only when the ignore rule does
not hide it, and no `change_on_branch` symbol exists in the tree today
(`tools/look.sh 'change_on_branch'` → 0 matches).

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the loop's landing record;
`guidelines/Backlog.recipes.md` section 7d "Refusals, records and the landing" carries the paragraph this change
adds, beside the #1264 paragraph on a refused `end-item` commit.

**Surface counted before the plan.**
surface: 1 case added, 1 index arm added, 1 engine function added (`change_on_branch`), 1 engine call site in
`cmd_end_item`, 1 fixture realigned (`tier_b_change`), 1 guideline paragraph added, 1 layout row raised —
`tools/look.sh 'changeCopies' --path tools/loop` prints 11 matches in 7 files before the fix; the
`tier_b_change` fixtures that assert the prepared-change path are named by
`tools/look.sh 'tier_b_change' --path tools/loop/tests` (13 matches in 7 files).

**The single fix.** `change_on_branch` reads the branch's tree (`HEAD`) for the live change directory
`<family>/<change>` or its archived twin `<family>/archive/*-<change>/`; `cmd_end_item` reads the change the run
recorded for the item (`.changeCopies["<issue>"].change`) and, after its commits, refuses with
`LOOP-CHANGE-MISSING: the branch carries no <family>/<change> and no archived copy of it — the item is blocked, not
landed`. The refusal returns non-zero so the run reads the item as blocked and opens no request. The prepared-change
fixture commits its change at creation so the existing `clean#` cases keep carrying the change on their branch
(recorded decision 2026-12-17 12:05 on #1393: fix only the hunk that trips or teach the fixture, never relax the
guard).
