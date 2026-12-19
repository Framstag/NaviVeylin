# Proposal — the gate measures the merged base for structural checks

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7c

## Why

**Root cause.** The gate runs every step in the item's own worktree at its own HEAD, so a structural check whose
subject is two files compared against each other is measured on the item tree alone and never on the merge GitHub
builds with the moved base (`tools/loop/gate.sh:881` runs the base-red measurement in the item tree, and the item
steps in `start_step` run in the gate's cwd).

**Evidence, verified against the tree (issue #1434).** `tools/loop/gate.sh` resolves the base commit and runs the
owed step in the gate's worktree; nothing merges the base branch's current commit into a throwaway copy before a
structural step runs. The new case `gate#aStructuralCheckMeasuresTheMergeWithTheMovedBase`
(`tools/loop/tests/cases/gate.sh:2478`) pins the defect: on the base, with the item tree green and the base branch
having moved the file the check compares, the gate ran `./check-pair` in the item tree and exited green
(`evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`: XML `tests="1" failures="1"`). After the change it reports
`LOOP-GATE-MERGE: ./check-pair`, the failing case `notes#theTwoFilesAgree`, exits 1, and leaves no `merged-tree`
worktree behind (`evidence/after-change.log`, `evidence/after-change.xml`: XML `tests="1" failures="0"`).

**Owning capability and requirement.** `agent-issue-loop`, requirement "A structural check is measured over the
merge the request will build". The routing guideline is `guidelines/Backlog.recipes.md`, section 7c "The gate and its suite".

**Surface.** 1 case added (`tools/loop/tests/cases/gate.sh` and its arm in `tools/loop/tests/loop-case-index.sh`),
2 engine profile/engine files changed (`tools/loop/gate.sh`, `tools/loop/loop.conf`), 3 layout rows updated
(`tools/loop/layout.tsv`: `gate.sh`, `tests/cases/gate.sh`, `tests/loop-case-index.sh`), 1 guideline paragraph added
(`guidelines/Backlog.recipes.md`) — `git diff --stat`.
