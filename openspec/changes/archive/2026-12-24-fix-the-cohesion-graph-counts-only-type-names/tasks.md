# Tasks — fix-the-cohesion-graph-counts-only-type-names

- [x] 1.1 Red asserted on HEAD: add `packageCohesion#aDeclarationKeywordIsNotATypeName` in
      `tools/sensors/tests/sensor-cases.sh` and run
      `bash tools/sensors/tests/sensor-selftest.sh --case 'packageCohesion#aDeclarationKeywordIsNotATypeName'`;
      it fails with the four-file fixture measuring `1.000	4	4` instead of `0.250	4	1`
      (`evidence/red-on-HEAD.xml`, `tests="1" failures="1" errors="0"`, 2026-12-24T04:20:22Z).
- [x] 1.2 Fix `tools/sensors/metrics/package-cohesion.sh` graph awk so a declaration keyword or modifier is not
      recorded as a declared top-level type name.
- [x] 1.3 Add revert-check mutation `1.6` in `tools/sensors/tests/sensor-mutations.sh`; `--only 1.6` shows the
      named case red under the mutation and green after restore.
- [x] 1.4 Green run of `tools/sensors/tests/sensor-selftest.sh` with all cases; copy its XML into `evidence/`.
- [x] 1.5 Run the structural checks the gate plan names (`tools/check-portability.sh`,
      `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-openspec-hygiene.sh`,
      `tools/check-todo-references.sh`, `tools/check-case-names.sh`) and `tools/loop/evidence-check.sh`.
- [x] 1.6 `openspec validate fix-the-cohesion-graph-counts-only-type-names --strict` passes; archive the change
      before running the gate once.
