# tasks — fix-container-retirement-census

## 1. Red on HEAD

- [x] 1.1 Add the case the item owes — `close#AContainerWhoseChildrenAreClosedIsClosedByTheRun` — to
  `tools/issues/tests/issue-tooling-cases.sh:3309`, and run it against HEAD's `close.sh`.
  Verification: `evidence/red-HEAD.log` — the case fails on HEAD with `tests=1 failures=1`
  (2026-12-30T21:29:19Z): HEAD's `close.sh` refuses `--retire-container` as an unknown argument, so the
  container's own path does not exist at all. The tally is `evidence/red-HEAD.xml`.

## 2. The delta

- [x] 2.1 Write `specs/issue-backlog/spec.md`: one MODIFIED requirement — the authorisation requirement, its
  five existing scenarios carried unchanged and one added scenario naming the case — and one ADDED requirement,
  the container's own retirement, whose scenario names the same case.
  Verification: the delta's requirement text carries the container's exemption and no other; the five carried
  scenarios are byte-identical to the ones in `openspec/specs/issue-backlog/spec.md`.
- [x] 2.2 Write `proposal.md` (the root cause, the red test and its evidence, the owning requirement, the route)
  and `design.md` (the root cause, the single fix, the five alternatives the evidence eliminated, the blast
  radius, the rollback).
  Verification: `evidence/openspec-validate.log` — `openspec validate issue-backlog --type spec` and
  `openspec doctor` answer clean.

## 3. The closure path

- [x] 3.1 For each retirement, read the tracker whole, once, with the fields a census reads, and read the
  container's children and their states out of it.
  Verification: `tools/issues/close.sh:78` (`issues_tracker_set`), `tools/issues/close.sh:93`
  (`container_children`) and `tools/issues/close.sh:103` (`container_type_of`); the case's census names `#999`
  and `#943`.
- [x] 3.2 Read the census before the gate, so that the exemption from `missing-eligibility-label` is the
  container's own, and refuse a container that is not one, that names no sub-issue, or that has an open
  sub-issue — before any write.
  Verification: `tools/issues/close.sh:197` (the read) and `tools/issues/close.sh:293` (the refusals); the case
  asserts `container-open-child` for the container with an open sub-issue, `missing-eligibility-label` for a
  completed closure of that container, and `missing-eligibility-label` for an item that is not a container.
- [x] 3.3 Record the retirement under the container's own reason code: the census as the evidence, the settled
  state a retirement records, and the CLI's own spelling of a retirement.
  Verification: `tools/issues/close.sh:361` and `tools/issues/close.sh:428`; the case asserts
  `container_closed` in the closure's output and in its comment, and `--add-label status/retired` in the write.
- [x] 3.4 Make the pass that finds the containers itself: it retires the finished ones and reports the ones it
  left alone.
  Verification: `tools/issues/close.sh:210`; the case asserts `closed #1014 (container_closed)` and
  `left #1475 alone` in the pass's output, and that the pass closed no other container.
- [x] 3.5 Name no project value in the engine: the sweep's counter carries the engine's own word, and the JSON
  output keeps the key it already had.
  Verification: `evidence/portability.log` — `bash tools/check-portability.sh` answers `check-portability: OK`,
  the leak at `tools/issues/close.sh:249` (the flag's own argument naming the project value `retired`) is gone,
  and the sweep's JSON output still carries `retired`.

## 4. Green

- [x] 4.1 The case passes against the change.
  Verification: `evidence/green-HEAD.log` — `tests=1 failures=0` (2026-12-31T04:32:24Z), the tally in
  `evidence/green-HEAD.xml`.
- [x] 4.2 The whole issue-tooling suite passes with the new case in it.
  Verification: `evidence/tools_issue-tooling-selftest.sh.log` — `tests=229 failures=0`
  (2026-12-31T04:31:03Z), the tally in `evidence/tools_issue-tooling-selftest.sh.xml`.

## 5. The evidence and the archive

- [x] 5.1 Copy every artefact this change cites into its own `evidence/` directory and into the item's
  directory, so that each number in this file is carried by a file that exists.
  Verification: the change's `evidence/` holds the three logs and the three tallies this file names.
- [x] 5.2 Run the evidence check over the change.
  Verification: `evidence/evidence-check.log` — the check answers `ok` on every strict check (C3, C4, C5, C6).
