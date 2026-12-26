# Tasks

Reference: `proposal.md` for the condition and the surface, `design.md` for the fix. `skip_specs: true` (see
`.openspec.yaml`) — the change edits no requirement; it satisfies `documentation-ownership` "A guideline document
carries one kind of text".

The change touches no compiled file, so no Gradle task exists here: the structural checks that stand in are
`bash tools/check-doc-routes.sh`, `bash tools/check-rule-routes.sh`, `bash tools/check-openspec-hygiene.sh`,
`bash tools/check-todo-references.sh` and `bash tools/check-case-names.sh`, mapped for `*.md`/`guidelines/**` by
`tools/loop/loop.conf`'s `LOOP_GATE_SUITES`, plus the change's own probe.

## 1. Red case

- [x] 1.1 Write `evidence/red-probe.sh` with three cases — `purity#theBuildGateDocumentHoldsNoIssueCitation`,
      `purity#theBuildGateDocumentNamesNoBareIssueNumber` and `purity#theRationaleCompanionCarriesTheProvenance`
      (the counter-case) — and run it on the base content. Verify: `tests=3 failures=2`, the two failures named
      with their messages (8 issue citations; 2 bare numbers) and the counter-case green
      (`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`).
      *(spec: documentation-ownership, "A guideline document carries one kind of text")*
- [x] 1.2 Record the row's own reading beside it: on the base content the sensor prints six `BuildGate`/`issue`
      violations (lines 119, 121, 139, 200, 234, 265). Verify: the six lines the row prints are the six the
      probe's citation case would have counted on its own (`evidence/sensor-on-HEAD.log`).

## 2. Move the provenance

- [x] 2.1 `guidelines/BuildGate.md`: drop `(issue #796)`, `(issue #1007)`, `(issues #1006, #1083)`, the
      line-split `(issue`/`#1082)` and `(issue #1115 — …)` from §2a; `Since issue #971` from §2b;
      `(issue #1146)`, `**#1145**`/`**#908**` and `(issue #1154)` from §2c — leaving every rule statement and
      refusal path intact. Verify: the probe's two red cases pass.
- [x] 2.2 `guidelines/BuildGate.why.md`: state the same provenance under §2a, §2b and §2c. Verify: the
      counter-case still passes.
- [x] 2.3 Re-run the probe: `tests=3 failures=0` (`evidence/green-after-fix.xml`, `evidence/green-after-fix.log`).
- [x] 2.4 Record the row's post-fix reading: the `normative-purity` row prints no `BuildGate`/`issue` violation
      (`evidence/sensor-after-fix.log`).
- [x] 2.5 `AGENTS.md` and `tools/doc-routes.json`: restate the two section-size ranges the shrink moved
      (1.7–9.7 → 1.7–9.5 kB, 1.8–9.7 → 1.8–9.5 kB) and rename the two §2c rules the removal shortened. Verify:
      `check-doc-routes.sh` and `check-rule-routes.sh` pass.

## 3. Verification

- [x] 3.1 The structural checks the gate maps for a `guidelines/**` delta run green on the change
      (`evidence/struct-checks.log`).
- [x] 3.2 `bash tools/loop/evidence-check.sh <the change dir> --root .` reports no refusal
      (`evidence/evidence-check.log`).
- [x] 3.3 The gate runs once over the completed change (`evidence/gate.log`).
