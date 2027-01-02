# Proposal — the rebase merges a declaration row by each column's rule

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Root cause.** `resolve_declaration_conflicts` (`tools/loop/worktree.sh:1503`) resolves a conflict in
`tools/loop/layout.tsv` by taking every row from the commit being replayed (`:3`) and raising only field 2 to the
base's larger bound. Field 5 — the `owns` cell `driver#anOwnedFunctionIsInItsOwnersFile` reads — is carried whole
from the branch, so a base that added an owner to a row is silently lost by a branch whose row predates it. The
function also writes each arm's fixed rows to `"$f"`, a path relative to the caller's project tree and not to the
worktree being rebased, so the merged table lands beside the worktree while the worktree's conflicted file is staged
and committed unchanged.

**Evidence, verified against the tree (issue #1907).** On base `3fb32fee8bf8f346bb7d2f9be8b2814e64c68136`, the case
`worktree#theBranchIsRebasedOntoTheBaseBeforeItIsPublished` fails with `the rebased row keeps the base's new owner
beside the branch's raised bound, sorted and deduplicated: expected '80|retire_completed_containers retire_old', got
'50|retire_old retire_completed_containers\n80|retire_old'` — XML `tests="1" failures="1"`,
`evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`. The incident is measured 2027-01-01: the `#1893` branch
lost `retire_completed_containers` from `close-arm.sh`'s owns list, and its table satisfied the driver case only once
the owner was appended by hand and the table regenerated.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` requirement "A conflicting standing
request is rebased at the boundary" (`:8365`) owns the rebase's conflict arms; this change **adds** the requirement
"A rebase resolves a declaration conflict by its written rule" beside it, and `guidelines/Backlog.recipes.md`
section 7d "Refusals, records and the landing" carries the paragraph (`:2025`).

**Surface counted before the plan.**
surface: 1 case extended, 1 engine file edited (`worktree.sh`), 1 bound row raised, 1 guideline paragraph, 1 mutation
run — `tools/look.sh 'resolve_declaration_conflicts|layout\.tsv' --path tools/loop` (162 matches in 21 files).

## What changes

- `tools/loop/worktree.sh` — the layout arm merges each column by its rule: the bound takes the larger of the two
  sides' numbers and the `owns` cell is the union of both sides' names, sorted and deduplicated, and a union that
  would hand one function to two files refuses the resolution. Every arm writes its fixed rows to the worktree's
  conflicted path (`"$worktree/$f"`).
- `tools/loop/layout.tsv` — the `worktree.sh` bound is raised for the added lines, with its reason.
- `tools/loop/tests/cases/worktree.sh` — `worktree#theBranchIsRebasedOntoTheBaseBeforeItIsPublished` gains the case
  a base-added owner and a branch-raised bound, and the double-claim refusal.
- `guidelines/Backlog.recipes.md` section 7d — the paragraph stating the declaration-conflict rule.

## Impact and rollback

Additive and confined to the loop engine: a rebase that previously carried the branch's `owns` cell now unions the
two sides, so a table that satisfied `driver#anOwnedFunctionIsInItsOwnersFile` before still does. Rollback is
reverting `worktree.sh` and the bound row.
