# Design — The land queue names only a landable branch

LOOP-ROUTE: guidelines/Backlog.recipes.md §7e

## Root cause

The report builds `$branch_table` from the local repository alone (`tools/loop/report.sh:687`) and its
land-action loop (`tools/loop/report.sh:1294`–`1308`) turns every branch with `ahead > 0` into a `land` action.
That predicate asks only what a branch carries by patch identity; it never asks whether the branch is landable:
whether the forge holds it, or whether the item it belongs to already landed on the base. Local-only wip branches
(#943, #982) and a closed item's superseded competing branch (#707) were therefore offered as landings every pass.

## The single fix

In the land-action loop, after the branch's owner is resolved and before `action_add land`:

1. The branch is skipped when `git -C "$LOOP_ROOT" ls-remote --exit-code --heads origin "refs/heads/$branch"`
   does not succeed — the same forge check `tools/loop/leftovers.sh:759` already uses.
2. When the branch has an owner, it is skipped when the base history already carries a commit whose subject names
   the item, `git log --format=%s "${base:-HEAD}"` matching `(#$owner)` — the landing a competing branch may not
   replace.

Everything the report already did stays: `branches:` and `landed, removable:` are unchanged, and a published
branch with unlanded work for an item not landed on the base is named exactly as before. The unmergeable arm's
`land` action (`tools/loop/report.sh:1286`) is owned by the recorded refusal and is not part of this loop.

## Blast radius

- `tools/loop/report.sh`: 8 lines added in the land-action loop; no shared function added or renamed, so
  `shared.tsv` is unchanged.
- Cases/fixtures: two new cases in `tools/loop/tests/cases/report.sh`; two existing report cases and the
  `project_with_every_action_class` helper in `tools/loop/tests/loop-cases.sh` now publish the branch they
  expect the report to name as a landing, because an unpublished branch is no longer eligible.
- `guidelines/Backlog.recipes.md` section 7e gains the paragraph stating the rule.
- `tools/feature-list/specs.json` needs no row: the delta adds no capability id, and `agent-issue-loop` is
already classified there.

No compiled file changes; verification is the loop shell suite plus the gate's deterministic checks.

## Alternatives eliminated

- Filtering at the `$branch_table` build (`:687`) was rejected: it would also hide unpublished branches from
  `branches:` and from `landed, removable:`, changing the leftover listing that #228 and #1765 both leave alone.
- Asking the tracker whether the item is closed (`gh issue view`) was rejected: the evidence in both red cases is
  in the git history (a base commit naming `(#N)`), and a forge/tracker call would make the report depend on a
  network and credentials for a fact the base already records. A branch whose item is closed but not landed is
  still eligible to be landed, which is the behaviour both classes in the issue expect.
- Treating an unreachable `origin` as "held" was rejected: the loop's own branches live on the forge, and a
  local-only branch is precisely the #943/#982 class the item names.

## Rollback

Delete the eligibility block in the land-action loop and the section 7e paragraph; the two new cases return to red on
the base and the realigned fixtures still pass.
