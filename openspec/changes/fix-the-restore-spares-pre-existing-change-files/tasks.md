# Tasks — the restore spares a pre-existing ignored change record

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7a for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-9.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `run#aPreExistingIgnoredChangeIsSparedByTheRestore`: the fixture gitignores `openspec/changes/*/`, holds a
      pre-existing record, the worker writes `demo-owned.txt`, and the case reads the kept patch naming the
      pre-existing record, the record and its content still standing, and the round's own write taken back.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#aPreExistingIgnoredChangeIsSparedByTheRestore'`
      fails on the base with `the restore removed a pre-existing ignored change record the round did not write` —
      `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`, `2026-12-18T23:55:30Z`).

## 2. The record reading and the restore guard

- [x] 2.1 `tools/loop/evidence.sh` — add `project_records_state`, the sorted ignored paths under
      `LOOP_UNTRACKED_RECORD_DIR`.
      Verify: the new case passes and `run#childWriteOutsideTheWorktreeIsNoted` stays green (`evidence/after-change.log`,
      `evidence/after-change.xml`).
- [x] 2.2 `tools/loop/child.sh` — snapshot `before_records=$(project_records_state)` beside `before=$(project_state)`
      and pass it with the kept patch to `restore_project_difference`.
      Verify: `bash -n tools/loop/child.sh`; both focused cases pass.
- [x] 2.3 `tools/loop/leftovers.sh` — `restore_project_difference` adds the record paths that appeared since the
      snapshot and skips a patch path the before record reading already held, so a pre-existing ignored record is
      spared while the round's own ignored write is restored.
      Verify: both focused cases pass; reverting only the new skip line makes the new case fail with the same red
      message — `evidence/mutation-1479-1.log`.
- [x] 2.4 `tools/loop/layout.tsv`, `tools/loop/shared.tsv`, `tools/loop/tests/loop-mutations.sh` — realign the bounds
      for `evidence.sh`, `child.sh`, `leftovers.sh`, `tests/cases/run-9.sh`, `tests/loop-case-index.sh` (and
      `tests/cases/run-7.sh` for the base commit's 5 lines), declare `project_records_state` as shared, and update
      mutation records `1125.1` / `1126.1` to the new call line.
      Verify: `driver#noEngineFileExceedsItsBound`, `driver#theSharedNamesAreDeclared`,
      `bash tools/loop/tests/loop-mutations.sh --check` all pass (`evidence/driver-checks.log`).

## 3. The guideline and the delta

- [x] 3.1 `guidelines/Backlog.recipes.md` section 7a — the restore paragraph states that a pre-existing gitignored
      change record the record-dir reading already held is spared (issue #1479).
      Verify: `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-openspec-hygiene.sh`,
      `tools/check-todo-references.sh`, `tools/check-case-names.sh` pass (`evidence/structural-checks.log`).

## 4. Checks before the gate

- [x] 4.1 `tools/loop/evidence-check.sh`, `openspec validate --strict`, structural checks and the mutation check pass.
      Verify: `evidence/evidence-check.log`, `evidence/structural-checks.log`, `evidence/measure.log`.

## 5. Classification and archive

- [x] 5.1 The delta's capability is `agent-issue-loop`, already classified in `tools/feature-list/specs.json`
      (`area: build-tooling`, `userVisible: false`, `surfaces: []`); no unnamed id is introduced, so no new row is
      owed.
- [x] 5.2 Archive the change with the delta it merges (`openspec archive --yes`) before the gate.
