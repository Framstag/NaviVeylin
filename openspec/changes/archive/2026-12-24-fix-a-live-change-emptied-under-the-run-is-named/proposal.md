# Proposal — a live change that lost its files is named by the pre-screen arm

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Root cause.** `tools/loop/prescreen-arm.sh:25` (`pre_screen`) streams `tools/loop/prescreen.sh`, which reads
the tracker's queue and never walks the live change set: a directory under the configured change family
(`LOOP_CHANGE_SOURCE_DIR`, `openspec/changes`) holding its `.openspec.yaml` and no other file is a change
that has lost every artifact, and nothing reports it, so the run continues, works items and ends ok (issue
#1530).

**Evidence, verified against the tree (issue #1530).** The red case
`run#aChangeEmptiedUnderTheRunIsNamed` fails on base `b1a54776ce7ce7d4dc17c2ba9f56b4f3ebd0ba79` with the guard
absent: `a run whose live change lost its files is refused by its pre-screen arm: expected '5', got '0'` —
XML `tests="1" failures="1"` (`2026-12-24T06:11:56Z`), `evidence/red-on-HEAD.log` and
`evidence/red-on-HEAD.xml`. On the base `pre_screen` never reads the change family, so an emptied directory
is invisible and the run reaches the stub worker with exit 0.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the pre-screen arm's
refusals; `guidelines/Backlog.recipes.md` section 7d "Refusals, records and the landing" carries the
paragraph this change adds beside the boundary pre-screen refusal (issue #1472).

**Surface counted before the plan.**
surface: 1 case added, 1 index row added, 1 engine file edited (`prescreen-arm.sh`), 3 layout bounds raised,
1 mutation row added, 1 event vocabulary row added, 1 guideline paragraph added, 1 requirement added —
`tools/look.sh 'change-empty'` (0 matches in 0 files before the fix), `tools/look.sh 'pre_screen'` (52 matches
in 20 files) and `tools/look.sh 'openspec/changes'` (17122 matches in 1772 files)

## What changes

A pre-screen pass refuses a run whose live change set holds an emptied directory: it prints
`change-empty=<path>` for each such directory and returns `LOOP_REFUSE` (5) before any item is selected, so
the run records the arm's exit status and starts no agent.
