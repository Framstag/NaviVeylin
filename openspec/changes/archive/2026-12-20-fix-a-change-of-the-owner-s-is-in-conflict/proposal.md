# Proposal — a conflicting owner's request is rebased from the forge head and its declaration conflict resolved in the worktree

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## What Changes

The boundary rebase of a conflicting standing request takes the branch head the forge holds as its source and,
when the run was asked to publish, pushes the rebased head back so the request stops conflicting on the forge. A
rebase conflict confined to a declaration file (`tools/loop/layout.tsv`, `openspec/specs/*/spec.md`,
`tools/loop/tests/**`) is resolved by its written rule inside the worktree, leaving the caller's project tree
untouched. The two cases, their index row, the mutation records and the layout bounds hold the rule.

## Why

**Root cause.** The boundary pass offered a `CONFLICTING` standing request to `rebase_onto_base`
(`tools/loop/leftovers.sh:677`), which called `worktree.sh rebase-onto` on whatever the local branch ref held and
never published the rebased head. A local rewrite an earlier boundary made and never pushed was therefore rebased
in place while the forge's branch — the head the pull request points at — stayed stale, so the request kept reading
`CONFLICTING`. The same rebase's declaration resolver (`resolve_declaration_conflicts`,
`tools/loop/worktree.sh:1373`) wrote its merged file to `$f` relative to the caller's working directory instead of
the worktree, leaving the caller's project tree dirty and the branch carrying the conflict markers.

**Evidence, verified against the tree (issue #1490).** On base `a70155fe34a5e662e8f0f97ed83f5265d6f802fc` the
red case `run#aConflictingStandingRequestIsRebasedAtTheBoundary` fails with `the boundary published the rebased
standing branch: expected '7705091c22498b658621079ce646335f31e06fa9', got 'bbbfa2d6d800fede755b914bbcf6d20f7183f413'`,
and `run#aDeclarationConflictIsRebasedInTheWorktree` fails with `the rebased branch carries no conflict markers:
'<<<<<<<' should not appear in: <<<<<<< HEAD` — XML `tests="2" failures="2"` (`2026-12-20T16:55:07Z`),
`evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`. With the fix the same two cases pass — XML
`tests="2" failures="0"` (`2026-12-20T16:55:29Z`), `evidence/after-change.log` and `evidence/after-change.xml` — and
the affected cases pass in `evidence/focused-cases.log`.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the boundary rebase of a
conflicting standing request; `guidelines/Backlog.recipes.md` section 7d "Refusals, records and the landing"
carries the paragraph this change amends.

**Surface counted before the plan.**
surface: 1 case rewritten, 1 case added, 1 index row added, 3 mutation rows (1 rewritten, 2 added), 5 layout rows
raised, 4 engine files changed, 1 guideline paragraph amended, 2 spec requirements with 2 scenarios —
`tools/look.sh 'rebase_onto_base|resolve_declaration_conflicts' --path tools/loop` (10 matches in 5 files) and
`tools/look.sh 'aConflictingStandingRequestIsRebasedAtTheBoundary|aDeclarationConflictIsRebasedInTheWorktree'`
(27 matches in 13 files); the census output is `evidence/surface.log`.
