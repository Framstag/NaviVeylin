# Tasks — the scheduled generation run

- [x] 1. Add the run's own structural check and its suite: `tools/check-feature-list-schedule.sh` and
      `tools/tests/check-feature-list-schedule-selftest.sh` (9 cases, one per assertion of the check). Take the
      red proof on the base commit `2b4c02b`: the suite reports `1 of 9 cases passed`, exit 1, at
      2026-12-30T22:24:36Z (`evidence/red-on-base.log`), the case
      `feature-list-schedule#theScheduledRunCarriesTheVersion` being the one that fails because the tree carries no
      workflow.
- [x] 2. Add the run itself: `.github/workflows/feature-list.yml` (a cron and a dispatch with a `version` input,
      the tool with `--release` and `--phrase-cmd`, the commit of the three documents) and the seam's harness
      `tools/feature-list/phrase-pi.sh` (one one-shot `pi -p` per area). Verified by the same suite, now
      `9 of 9 cases passed`, exit 0, at 2026-12-30T22:24:23Z (`evidence/green-suite.log`).
- [x] 3. Register the suite and run it in CI: the row in `tools/case-harnesses.json` that declares its cases, and
      the step "Check the feature-list schedule" in `.github/workflows/build.yml`. Verified by
      `bash tools/tests/check-case-names.sh` (`evidence/check-case-names.log`), which reads the declared names of
      every harness and the `**Case**:` lines of the shipped and open specs.
- [x] 4. State the rule and route it: `guidelines/FeatureList.md`'s section 11 (five rules), the row in `AGENTS.md` that
      routes the feature documents, and the two entries in `tools/doc-routes.json` (the guideline's own route and
      the `.github/workflows/**` route). Verified by `bash tools/check-doc-routes.sh` and
      `bash tools/check-rule-routes.sh` (`evidence/check-doc-routes.log`, `evidence/check-rule-routes.log`), both
      green, and by `bash tools/check-doc-routes.sh --sizes`, whose measurement of the new section (2 368 bytes,
      33 lines) is
      the figure `AGENTS.md`'s row now states.
- [x] 5. Write the delta: `openspec/changes/fix-the-feature-documents-are-regenerated-on-a-schedule/specs/feature-list-generation/spec.md`
      — one requirement and nine scenarios, each naming exactly one case of the suite. Verified by
      `bash tools/check-openspec-hygiene.sh` and `bash tools/check-todo-references.sh`
      (`evidence/check-openspec-hygiene.log`, `evidence/check-todo-references.log`).
- [x] 6. No build, no device: this change compiles nothing, so the structural checks above stand in place of a
      build task — the check's own suite (9 cases), the four tree checks the gate's scope map names for this
      pathspec, and `bash tools/check-openspec-hygiene.sh`, which reads the delta's shape after the archive has
      merged it (`evidence/check-openspec-hygiene.log`).
- [x] 7. Name the new check in the gate's own selection, so it is a step and not a file no glob measures: four
      `glob|command` pairs in `tools/loop/loop.conf`'s `LOOP_GATE_SUITES` (each new path's own, and
      `.github/workflows/feature-list.yml`'s). Verified by `bash tools/check-gate-coverage.sh`
      (`evidence/check-gate-coverage.log`, `unnamed=0`), which refuses a tracked path no glob names — the red this
      task repairs. The same census is red on the base's own `.githooks/pre-push` (#1879 landed no row for it), so
      `tools/gate-coverage-allow.txt` gains that one row with its reason; the repair is named in the item's report
      as a base defect.
