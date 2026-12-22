# Tasks — the refused pool lever is recorded

Reference: `proposal.md` for the evidence and the probe, `design.md` for the single fix and the alternatives the
profile eliminated, `guidelines/Backlog.recipes.md:315` (section 7b) for the section that gains the paragraph. No
requirement is added, so this change carries no `specs/` delta and no case.

## 1. The red probe

- [x] 1.1 `evidence/pool-refusal-probe.sh` — reads the body of section 7b (`guidelines/Backlog.recipes.md:315`),
      from its heading to the next `## ` heading, and requires `#946`, `raising the pool`, `59 steps`, `1 772`,
      `1 540 s (87 %)` and `54 s (3 %)` in it; writes one JUnit-shaped tally and its own timestamp.
      Verify: run against the section as the base `8e3861c4c0c8bff22a36ff291e30385b7497f420` carries it
      (`git show <base>:guidelines/Backlog.recipes.md` into the item's scratch root, passed as `--root`), it fails
      `tests=1 failures=1` — missing the six tokens (`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`).

## 2. The record

- [x] 2.1 `guidelines/Backlog.recipes.md:948` (section 7b) — one paragraph after the pool paragraph and before
      "A gate step is held to a bound of its own": raising `LOOP_GATE_POOL_JOBS` above 4 is refused, with the
      2026-11-16 profile (59 steps, 1 772 s, five steps at 1 540 s / 87 %, 46 steps under 10 s at 54 s / 3 %), the
      two giants and the next three, the pool's inability to overlap the five one-process steps, the value
      unchanged at 4, and `gate#thePoolSizeIsPaidForByTheStepsItOverlaps` named as the case a future revisit owes.
      Verify: `bash evidence/pool-refusal-probe.sh` → `tests=1 failures=0` (`evidence/after-change.xml`,
      `evidence/after-change.log`).

## 3. The structural checks this delta owes

- [x] 3.1 `bash -n evidence/pool-refusal-probe.sh`, `bash tools/check-doc-routes.sh`,
      `bash tools/check-doc-values.sh`, `bash tools/check-openspec-hygiene.sh` and
      `bash tools/check-change-readiness.sh openspec/changes/fix-a-refused-pool-is-recorded` — the shell file
      parses (`bash-n exit=0`), every section reference resolves, the change's own `.openspec.yaml` declares
      `x-issue: 946`, the opened change is well formed, and the change's readiness line is
      `LOOP-CHANGE-READY: ok`. `check-openspec-hygiene.sh` is a whole-tree check: it reports five findings on
      other open changes that carry no `x-issue:` (named in `evidence/structural-checks.log`) and none on this
      change; that outside finding is a `NOTE:` in the report, not this delta's to fix.
      Verify: `evidence/structural-checks.log` carries each exit status.

## 4. Verification

- [x] 4.1 The probe green on the change (`evidence/after-change.xml`, `evidence/after-change.log`), and both tallies
      copied into the item's evidence directory as they are produced.
- [x] 4.2 `bash tools/loop/measure.sh --change fix-a-refused-pool-is-recorded` — the block this change records, its
      pathspec and the checks it owes (`evidence/measure.log`). No compiled file is touched, so no build and no
      Gradle task is owed; the structural checks above stand in.
- [x] 4.3 The gate is deferred to the run's gate child; this worker leaves the change unarchived and reports
      `LOOP-DIFF-READY`, not a gate line.
