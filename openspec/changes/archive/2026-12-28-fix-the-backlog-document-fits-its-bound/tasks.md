# Tasks

Reference: `proposal.md` for the condition and the surface, `design.md` for the cut's rules. `skip_specs: true`
(see `.openspec.yaml`) — the change edits no requirement; it satisfies `documentation-ownership` "The routing
cost is measured" by moving sections the document carried.

The change touches no compiled file, so no Gradle task exists here: the structural checks that stand in are
`bash tools/check-doc-routes.sh`, `bash tools/check-rule-routes.sh`, `bash tools/check-doc-values.sh`,
`bash tools/check-openspec-hygiene.sh`, `bash tools/check-todo-references.sh` and `bash tools/check-case-names.sh`
on the repository, mapped for `*.md` by `tools/loop/loop.conf`'s `LOOP_GATE_SUITES`, plus the change's own probe.

## 1. Red case

- [x] 1.1 Write `evidence/red-probe.sh` with three cases — `docsize#theBacklogDocumentFitsItsBound`,
      `docsize#theWritingAndWorkSectionsMovedToTheirDocument` and `docsize#theToolingDocumentFitsItsBound` (the
      counter-case) — and run it on the base content. Verify: `tests=3 failures=2`, the two failures named with
      their messages (60952 > 32000; `BacklogWorkflow.md` does not exist) and the counter-case green
      (`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`, 2026-12-28T18:14:19Z).
      *(spec: documentation-ownership, "The routing cost is measured")*
- [x] 1.2 Record the row's own reading beside it:
      `SENSORS_ROW='{"scope":"normative-document"}' SENSORS_THRESHOLD=32000 bash tools/sensors/metrics/doc-context.sh`
      prints `Backlog.md bytes=60952 lines=594 (bound 32000 bytes)` and the violation verdict. Verify: the probe's
      60952 equals the row's measurement (`evidence/sensor-on-HEAD.log`).

## 2. Cut the sections

- [x] 2.1 `guidelines/BacklogWorkflow.md`: create the routed document carrying sections 5, 5a–5d and 6 unchanged
      from `Backlog.md` under a title and intro. Verify: the probe's
      `docsize#theWritingAndWorkSectionsMovedToTheirDocument` passes (6 headings; 31427 ≤ 32000), and the moved
      block is byte-identical to the base lines.
- [x] 2.2 `guidelines/Backlog.md`: replace sections 5, 5a–5d and 6's bodies with six stubs pointing at
      `BacklogWorkflow.md`, keeping their headings, and point the intro at the new document. Verify: the probe's
      `docsize#theBacklogDocumentFitsItsBound` passes (30664 ≤ 32000) and the document keeps its other sections
      unchanged.
- [x] 2.3 `AGENTS.md` and `guidelines/BacklogTooling.md`: split the routing row so `Backlog.md` keeps §1, §3 and
      §4 and a new row names `BacklogWorkflow.md` §5, §5a–§5d (priced) and §6; retarget the intro. Verify:
      `bash tools/check-doc-routes.sh` reports no missing document and no unresolved reference.
- [x] 2.4 `tools/doc-routes.json`: move the `Backlog.md` §5/§5a–§5d sections and the eleven §5a/§5b named rules to
      `BacklogWorkflow.md`, and add a `guidelines/Backlog[.W]*` route carrying `BacklogWorkflow.md` §5, §5a–§5d
      and §6 and those rules; keep `guidelines/Backlog.*` carrying `Backlog.md` §3, §4, §14 and its loop index. Verify:
      `bash tools/check-rule-routes.sh` reports every glob matches the tree and every named rule reached, and
      `bash tools/check-doc-routes.sh` resolves every rule reference.

## 3. Completion

- [x] 3.1 Run the probe again on the changed tree. Verify: `tests=3 failures=0`
      (`evidence/green-after-fix.xml`, `evidence/green-after-fix.log`), 30664 and 31427 bytes, six stubs in
      `Backlog.md`.
- [x] 3.2 Record the post-fix reading: `evidence/sensor-after-fix.log` carries `Backlog.md bytes=30664 lines=294`,
      `BacklogWorkflow.md bytes=31427 lines=335` and `BacklogTooling.md bytes=21247 lines=243`, both under bound.
- [x] 3.3 Run the structural checks the gate's plan names for the delta and repair each refusal. Verify:
      `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-doc-values.sh`,
      `tools/check-openspec-hygiene.sh`, `tools/check-todo-references.sh` and `tools/check-case-names.sh` all
      exit 0 (`evidence/struct-checks.log`).
- [x] 3.4 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-backlog-document-fits-its-bound --root .`
      and fix what it reports. Verify: exit 0 (`evidence/evidence-check.log`).
