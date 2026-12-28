# Tasks

Reference: `proposal.md` for the condition and the surface, `design.md` for the cut's rules. `skip_specs: true`
(see `.openspec.yaml`) — the change edits no requirement; it satisfies `documentation-ownership` "The routing
cost is measured" by moving sections the document carried.

The change touches no compiled file, so no Gradle task exists here: the structural checks that stand in are
`bash tools/check-doc-routes.sh`, `bash tools/check-rule-routes.sh`, `bash tools/check-doc-values.sh`,
`bash tools/check-openspec-hygiene.sh` and `bash tools/check-todo-references.sh` on the repository, mapped for
`*.md` by `tools/loop/loop.conf`'s `LOOP_GATE_SUITES`, plus the change's own probe.

## 1. Red case

- [x] 1.1 Write `evidence/red-probe.sh` with three cases — `docsize#theBuildDocumentFitsItsBound`,
      `docsize#theReleaseSectionsMovedToTheirDocument` and `docsize#theTestDocumentFitsItsBound` (the
      counter-case) — and run it on the base content. Verify: `tests=3 failures=2`, the two failures named with
      their messages (33772 > 32000; `BuildRelease.md` does not exist) and the counter-case green
      (`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`).
      *(spec: documentation-ownership, "The routing cost is measured")*
- [x] 1.2 Record the row's own reading beside it:
      `SENSORS_ROW='{"scope":"normative-document"}' SENSORS_THRESHOLD=32000 bash tools/sensors/metrics/doc-context.sh`
      prints `Build.md bytes=33772 lines=521 (bound 32000 bytes)` and the violation verdict. Verify: the probe's
      33772 equals the row's measurement (`evidence/sensor-on-HEAD.log`).

## 2. Cut the sections

- [x] 2.1 `guidelines/BuildRelease.md`: create the routed document carrying sections 5, 8 and 9 unchanged from
      `Build.md` under a title and intro. Verify: the probe's
      `docsize#theReleaseSectionsMovedToTheirDocument` passes (3 headings; 15480 ≤ 32000).
- [x] 2.2 `guidelines/Build.md`: replace sections 5, 8 and 9's bodies with stubs pointing at `BuildRelease.md`,
      keeping their headings, and retarget the §3 pointer to §9. Verify: the probe's
      `docsize#theBuildDocumentFitsItsBound` passes (18718 ≤ 32000) and the document keeps its other sections
      unchanged.
- [x] 2.3 `AGENTS.md`, `guidelines/Regulatory.md`, `guidelines/Regulatory.recipes.md` and the comment in
      `tools/tests/check-jvm-test-graph-selftest.sh`: retarget every pointer to the moved sections at
      `BuildRelease.md`, and name `BuildRelease.md` in the release row. Verify: `bash tools/check-doc-routes.sh`
      reports no missing document and no unresolved reference.
- [x] 2.4 `tools/doc-routes.json`: move the `Build.md` §5/§9 entries and seven §5 named rules to
      `BuildRelease.md`, and add a `guidelines/Build[.R]*` route carrying `BuildRelease.md` §5, §8 and §9 and
      those rules; keep `guidelines/Build.*` carrying `Build.md` §3. Verify: `bash tools/check-rule-routes.sh`
      reports every glob matches the tree and every named rule reached, and `bash tools/check-doc-routes.sh`
      resolves every rule reference.

## 3. Completion

- [x] 3.1 Run the probe again on the changed tree. Verify: `tests=3 failures=0`
      (`evidence/green-after-fix.xml`, `evidence/green-after-fix.log`), 18718 and 15480 bytes, headings 5, 8
      and 9 only in `BuildRelease.md` with stubs in `Build.md`.
- [x] 3.2 Record the post-fix reading: `evidence/sensor-after-fix.log` carries `Build.md bytes=18718 lines=307`
      and `BuildRelease.md bytes=15480 lines=230`, both under bound.
- [x] 3.3 Run the structural checks the gate's plan names for the delta and repair each refusal. Verify:
      `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-doc-values.sh`,
      `tools/check-openspec-hygiene.sh` and `tools/check-todo-references.sh` all exit 0
      (`evidence/struct-checks.log`).
- [x] 3.4 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-build-document-fits-its-bound --root .`
      and fix what it reports. Verify: exit 0 (`evidence/evidence-check.log`).
