# Proposal — a staged index is named at the start

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Root cause.** The run's start guard at `tools/loop/run.sh:699` checks only which branch the project tree is on;
a staged difference between the index and `HEAD` falls through to the generic project-dirt block
(`tools/loop/run.sh:940`), which tries to save a patch from `git diff` (empty for a staged-only change, such as a
staged deletion) and to restore with `git checkout -- <path>` (which restores from the staged index, not from
`HEAD`), and then refuses with the generic "uncommitted work" message that names no count, no staged index, and
misleadingly blames work the run could not attribute.

**Evidence against HEAD (issue #1815).** The red case
`run#aStagedIndexThatDisagreesWithHEADIsNamedAtTheStart` (`tools/loop/tests/cases/run-10.sh`) fails on base
`d13e77232f454588f81750e1616bb26311ff9939` with
`the refusal names the staged index: 'index disagrees with HEAD' not found` — XML `tests="1" failures="1"`
(`2026-12-29T10:06:36Z`), `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`. Measured 2026-12-29: a
project tree held 335 staged entries (271 D, 34 R, 28 M, 2 A) with zero untracked files, including a staged
deletion of `tools/loop/run.sh` that made the next launch exit 127.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` requirement
"The base a run records is the base branch's commit" (`:2630`) owns the start's checkout guards;
`guidelines/Backlog.recipes.md` section 7d (`:1518`) carries the refusal paragraphs.

**The single fix.** Refuse a project tree whose index disagrees with `HEAD` at the start, before the pre-screen and
before any item, under the event `refuse-tree-with-staged-changes` with the count of staged paths and at most the
first three of them printed; the owed case settles the shape as a named refusal rather than a silent normalise,
and a clean tree still starts.

**Surface counted before the plan.**
surface: 1 case added, 1 index arm added, 3 engine files edited (`run.sh`, `events.tsv`, `layout.tsv`), 1 guideline
section updated, 1 mutation record added — `tools/look.sh 'checkout_ref|refuse-tree-on-branch|project_dirt|uncommitted work' --path tools/loop` (42 matches in 15 files; `run.sh` carries 23, `events.tsv` 2)

## Impact

Affected files: `tools/loop/run.sh`, `tools/loop/events.tsv`, `tools/loop/layout.tsv`,
`tools/loop/tests/cases/run-10.sh`, `tools/loop/tests/loop-case-index.sh`, `tools/loop/tests/loop-mutations.sh`,
`guidelines/Backlog.recipes.md`, and the capability spec delta. Additive to the start's refusals; rollback is
reverting the commit.
