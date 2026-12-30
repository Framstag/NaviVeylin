# Tasks

Reference: `proposal.md` for the condition and the surface, `design.md` for the fix. `skip_specs: true` (see
`.openspec.yaml`) — the change edits no requirement; it satisfies `documentation-ownership` "A guideline document
carries one kind of text".

The change touches no compiled file, so no Gradle task exists here: the structural checks that stand in are
`bash tools/check-doc-routes.sh`, `bash tools/check-rule-routes.sh`, `bash tools/check-openspec-hygiene.sh`,
`bash tools/check-todo-references.sh` and `bash tools/check-case-names.sh`, mapped for `*.md`/`guidelines/**` by
`tools/loop/loop.conf`'s `LOOP_GATE_SUITES`, plus the change's own probe.

## 1. Red case

- [x] 1.1 Write `evidence/red-probe.sh` with three cases —
      `purity#theBacklogDocumentHoldsNoIssueCitation`, `purity#theBacklogDocumentHoldsNoDatedMeasurement` and
      `purity#theRationaleCompanionCarriesTheProvenance` — and run it on the base content. Verify:
      `tests=3 failures=2`, the failures named with their messages (1 issue citation; 2 of 3 moved citations)
      (`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`).
      *(spec: documentation-ownership, "A guideline document carries one kind of text")*
- [x] 1.2 Record the row's own reading beside it: on the base content the sensor prints one `Backlog`/`issue`
      violation at line 107 (`evidence/sensor-on-HEAD.log`).

## 2. Move the provenance

- [x] 2.1 `guidelines/Backlog.md`: drop the run figures and `issue #938` citation from the `epic-stalled` rule
      paragraph (lines 107–108), leaving every rule statement, refusal path, verdict name and case name intact.
      Verify: the probe's issue-citation case passes.
- [x] 2.2 `guidelines/Backlog.why.md`: state the stalled-container rationale under the existing section-3
      anchor. Verify: the third case passes.
- [x] 2.3 Re-run the probe: `tests=3 failures=0` (`evidence/green-after-fix.xml`, `evidence/green-after-fix.log`).
- [x] 2.4 Record the row's post-fix reading: the `normative-purity` row prints no `Backlog`/`issue` violation
      (`evidence/sensor-after-fix.log`).

## 3. Verification

- [x] 3.1 The structural checks the gate maps for a `guidelines/**` delta run green on the change
      (`evidence/struct-checks.log`).
- [x] 3.2 `bash tools/loop/evidence-check.sh <the change dir> --root .` reports no refusal
      (`evidence/evidence-check.log`).
- [x] 3.3 The gate runs once over the completed change (`evidence/gate.log`).
