# Proposal — a gitignored path the round did not write stands

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7a

## Why

**Root cause.** `restore_project_difference` (`tools/loop/leftovers.sh:639-642`) takes back every path the
difference names that the index does not carry with `git -C "$LOOP_ROOT" clean -qfd -- "$p"` followed by
`rm -rf -- "$LOOP_ROOT/$p"`. An ignored path is never in the index, so a gitignored path the function is handed is
deleted — files one at a time, their directories left standing, the shape observed on 2026-12-18 as the two
planning-set deletions.

**Evidence, verified against the tree (issue #1496).** The red case
`run#anIgnoredPathTheRoundDidNotWriteStands` fails on base `42ff9c8115f224a77f4bd34b7c8bd53b8dcf8bc7` with the
change absent: `a gitignored path the round did not write is left standing: expected 'the operator own file',
got ''` — XML `tests="1" failures="1"` (`2026-12-27T04:46:40Z`), `evidence/red-on-HEAD.log` and
`evidence/red-on-HEAD.xml`.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the requirement "The restore
names what it could not take back" (`:7516`); `guidelines/Backlog.recipes.md` section 7a "Running one item: the
script, the child and the package" carries the paragraph this change amends.

**Surface counted before the plan.** `tools/look.sh 'restore_project_difference' --path tools` reports
`LOOK: 11 matches in 9 files` (the owner function, its caller, the case and mutation sites, the layout row, the
shared-name row and one comment); the delta adds one case and its index row, one mutation record, one guard in the
restore, raises one layout bound and adds one sentence to the guideline. Nothing outside `tools/loop/` changes.

## What changes

- `tools/loop/leftovers.sh` — `restore_project_difference`: in the untracked arm, a path `git check-ignore` names as
  ignored is left standing.
- `tools/loop/tests/cases/run-9.sh`, `tools/loop/tests/loop-case-index.sh` — the red case and its row.
- `tools/loop/tests/loop-mutations.sh` — mutation record `1496.3`.
- `tools/loop/layout.tsv` — the raised `leftovers.sh` bound.
- `guidelines/Backlog.recipes.md` section 7a — one sentence.
- `openspec/changes/fix-an-ignored-path-the-round-did-not-write-stands/specs/agent-issue-loop/spec.md` — the
  requirement clause and the scenario.
