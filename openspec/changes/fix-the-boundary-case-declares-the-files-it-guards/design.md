# Design — the boundary case declares the state files it guards

## Root cause

The guard case's first-line `# files:` declaration names only the state entry `tools/loop/state.sh`; the state entry
sources the per-family files (`state-item.sh`, `state-queue.sh`, `state-run.sh`, `state-common.sh`,
`state-readers.sh`), and the change that added the case edited those family files, so the suite's `--files` and
`--from-git` selection never picked the case for a diff to the files it guards.

## The single fix

Declare the state family files the case reaches in `run#theStartNamesTheBoundaryThatOfferedIt`
(`tools/loop/tests/cases/run-9.sh:580`), and add the red case
`driver#theBoundaryCaseDeclaresTheFilesItGuards` (`tools/loop/tests/cases/driver.sh:2933`) with its list row and
dispatch row. The case reads `--case-files` and asserts the boundary case's declaration names `state-item.sh`,
`state-queue.sh` and `state-run.sh`.

## Blast radius

Test sources only: `tools/loop/tests/cases/run-9.sh`, `tools/loop/tests/cases/driver.sh`,
`tools/loop/tests/loop-case-index.sh`, plus the change directory. No engine code, no spec delta, no layout bound.

## Rollback

Revert the four test-file changes; the declaration returns to `tools/loop/state.sh` only and the red case is removed.

## Alternatives eliminated

- **Adding the family files to the driver's general declaration check** (`driver#everyCaseDeclaresTheFilesItCanReach`)
  was eliminated: it would require every `run_state` case to declare the split family files at once, a suite-wide
  surface far beyond this item.
- **Moving the case out of the slow `run` group** was rejected by the recorded decision of 2026-12-19T17:17:43Z: the
  slow tier's shape is the suite's own question; this repair changes only the declared reach.
