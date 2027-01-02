# Tasks

Reference: `proposal.md` for the condition and the surface, `design.md` for the move's rule. `skip_specs:
true` (see `.openspec.yaml`) — the change edits no requirement; it satisfies `documentation-ownership` "The
routing cost is measured" by moving the measurement the document carried.

The change touches no compiled file, so no Gradle task exists here: the structural checks that stand in are
`bash tools/check-doc-routes.sh`, `bash tools/check-rule-routes.sh`, `bash tools/check-doc-values.sh`,
`bash tools/check-openspec-hygiene.sh`, `bash tools/check-todo-references.sh` and `bash tools/check-case-names.sh`
on the repository, mapped for `*.md` by `tools/loop/loop.conf`'s `LOOP_GATE_SUITES`, plus the change's own probe.

## 1. Red case

- [x] 1.1 Write `evidence/red-probe.sh` with three cases — `docsize#theMapRenderingDocumentFitsItsBound`,
      `docsize#theMeasurementMovedToTheRationale` and `docsize#theRuleStillStatesThePolicy` (the counter-case)
      — and run it on the base content. Verify: `tests=3 failures=2`, the two failures named with their
      messages (32080 > 32000; `why.md` lacks the block while `MapRendering.md` carries it) and the
      counter-case green (`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`).
- [x] 1.2 Record the row's own reading beside it:
      `SENSORS_ROW='{"scope":"normative-document"}' SENSORS_THRESHOLD=32000 bash tools/sensors/metrics/doc-context.sh`
      prints `MapRendering.md bytes=32080 lines=380 (bound 32000 bytes)` and the violation verdict. Verify: the
      probe's 32080 equals the row's measurement (`evidence/sensor-on-HEAD.log`).

## 2. Move the measurement

- [x] 2.1 `guidelines/MapRendering.why.md`: add a `## §4 Render Coalescing / Throttling — the follow-refresh
      latency measurement` section carrying the bullet from `MapRendering.md` §4 verbatim. Verify: the probe's
      `docsize#theMeasurementMovedToTheRationale` finds the marker there.
- [x] 2.2 `guidelines/MapRendering.md` §4: replace the seven-line bullet with the one pointer line to
      `MapRendering.why.md` §4. Verify: the probe's `docsize#theMeasurementMovedToTheRationale` finds no
      marker in the base document and `docsize#theRuleStillStatesThePolicy` stays green.
- [x] 2.3 Run the probe again on the changed tree. Verify: `tests=3 failures=0`
      (`evidence/green-after-fix.xml`, `evidence/green-after-fix.log`), with the post-fix byte count.
- [x] 2.4 Record the post-fix reading: `evidence/sensor-after-fix.log` carries
      `MapRendering.md bytes=31504 lines=374 (bound 32000 bytes)` and no violation line.
- [x] 2.5 Run the structural checks the gate's plan names for the delta and repair each refusal. Verify:
      `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-doc-values.sh`,
      `tools/check-openspec-hygiene.sh`, `tools/check-todo-references.sh` and `tools/check-case-names.sh` all
      exit 0 (`evidence/struct-checks.log`).

## 3. Completion

- [x] 3.1 Copy `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`, `evidence/green-after-fix.xml`,
      `evidence/green-after-fix.log`, `evidence/sensor-on-HEAD.log`, `evidence/sensor-after-fix.log` and
      `evidence/struct-checks.log` into the item's evidence directory beside the change.
- [x] 3.2 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-map-rendering-document-fits-its-bound --root .`
      and fix what it reports. Verify: exit 0 (`evidence/evidence-check.log`).
- [x] 3.3 Archive the change with the delta it merges: `openspec archive fix-the-map-rendering-document-fits-its-bound --yes`.
      Verify: the change moves under `openspec/changes/archive/` with a date prefix and the tree still builds
      its routes (`bash tools/check-doc-routes.sh` exit 0).
