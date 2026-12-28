# Proposal — The run's boundary announces a landing for a branch that must never land

## Why

The report's land queue reads every local branch that carries unlanded patches and offers it as a `land`
action, without asking whether the forge holds the branch or whether the item already landed on the base.
Observed in the loop logs: the boundary printed `land fix/issue-943-…` 1 130 times, `land fix/issue-982-…` 801
times and `land fix/issue-707-…` 244 times, for branches the forge never received (#943, #982) or a closed item's
competing branch that a later landing superseded (#707).

Root cause: `tools/loop/report.sh:1294`–`1308` — the land-action loop reads `$branch_table` built from
`git -C "$LOOP_ROOT" branch --list 'loop-*' 'fix/issue-*'` at `tools/loop/report.sh:687` and adds a `land`
action for every branch with `ahead > 0`; it never asks `git ls-remote --exit-code --heads origin
"refs/heads/$branch"` (the forge check already used at `tools/loop/leftovers.sh:759`) and never checks whether
the base history already names the item owner (`(#N)`).

Red test on HEAD (timestamp 2026-12-28T12:16:24Z):

- `report#aBranchTheForgeDoesNotHoldIsNoAction` fails — XML `tests=2 failures=2 errors=0`
  (`evidence/red-on-HEAD.xml`): a local-only branch `fix/issue-21-local-wip` is named as a landing alongside the
  published branch.
- `report#aLandedItemsBranchIsNoAction` fails — the same XML: `fix/issue-23-stale` is named as a landing though
  `origin/main` carries `feat: the landed fix (#23)`.

Owning capability and requirement: `openspec/specs/agent-issue-loop/spec.md`, "The report names the actions the
caller owes" / "A branch whose patches are in the base is not an action" — a branch is named by the work a caller
may actually land.

Owning guideline section: `LOOP-ROUTE: guidelines/Backlog.recipes.md §7e` (Leftovers, the report and the queue) —
the paragraph added there states the land queue's two eligibility questions.

Surface census (Phase A step 5):

```
tools/look.sh 'branch_table|action_add land|ls-remote --exit-code --heads origin'
LOOK: 10 matches in 2 files
tools/look.sh 'land fix/|land loop-' --path tools/loop/tests
LOOK: 13 matches in 1 files
```

Surface: 2 cases added, 3 fixtures realigned (two existing report cases and the shared
`project_with_every_action_class` helper publish the branch they expect as a landing) — fits one capability delta
and one change (10 engine sites over 2 files against 300 worker turns).

## What changes

The land-action loop in `tools/loop/report.sh` applies one eligibility predicate to each branch: it is named as
a landing only when the forge holds it (`git ls-remote --exit-code --heads origin refs/heads/<branch>` succeeds)
and it has an owner whose item is not already named by a commit on the base (`git log --format=%s <base>` contains
`(#<owner>)`). The rule is additive in the report's behaviour: a published branch with unlanded work for an item
not landed on the base is still named exactly as before.

## Impact

- `tools/loop/report.sh` — the land-action loop's eligibility check and its comment.
- `tools/loop/tests/cases/report.sh` — two new cases; three existing fixtures publish the branch they expect to
  land (`report#landedBranchesAreNamedAsRemovable`, `report#actionsNameDecisionAndBranch`).
- `tools/loop/tests/loop-cases.sh` — `project_with_every_action_class` publishes its branch.
- `tools/loop/tests/loop-case-index.sh` — the two new case rows and their arms.
- `tools/loop/tests/loop-mutations.sh` — mutation records `1765.1` and `1765.2`.
- `tools/loop/layout.tsv` — raised bounds with reasons for `report.sh`, `tests/cases/report.sh` and
  `tests/loop-case-index.sh`.
- `guidelines/Backlog.recipes.md` section 7e — states the land queue's eligibility rule.

No new capability id is introduced, so `tools/feature-list/specs.json` already classifies `agent-issue-loop`
(`area: build-tooling`, `userVisible: false`, no surfaces) and needs no row.

No compiled file is touched, so no Gradle build is owed; the structural check is the loop shell suite's own
cases and the deterministic checks the gate lists.

Rollback: revert the single eligibility block in `tools/loop/report.sh` and the guideline paragraph; the new
cases return unchanged to the red state they were written from.
