# Tasks

Reference: `proposal.md` for the condition and the surface, `design.md` for the fix. `skip_specs: true` (see
`.openspec.yaml`) — the change edits no requirement; it satisfies `documentation-ownership` "A normative document
carries no rationale and no procedure".

The change touches no compiled file, so no Gradle task exists here: the structural checks that stand in are the
checks the gate maps for a `guidelines/**` delta, plus the change's own probe.

## 1. Red case

- [x] 1.1 Write `evidence/red-probe.sh` with three cases —
      `docpurity#theMapRenderingDocumentCarriesNoIssueReference`, `docpurity#theFollowRuleStays` and
      `docpurity#theMovedProvenanceIsInTheWhyCompanion` — and run it on the base content. Verify:
      `tests=3 failures=2`, the two failures named (1 issue citation; no `#124` in the companion), the
      counter-case green (`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`).
      *(spec: documentation-ownership, "A normative document carries no rationale and no procedure")*
- [x] 1.2 Record the row's own reading beside it: on the base content the sensor prints the `MapRendering`/`issue`
      violation at line 345. Verify: the line the row prints is the line the probe's citation case counted
      (`evidence/sensor-on-HEAD.log`).

## 2. Move the provenance

- [x] 2.1 `guidelines/MapRendering.md`: remove the measured bullet at §4 lines 344-350 — the only `issue #N`
      citation in the document — leaving the follow-refresh rule at line 333 and every other section intact.
      Verify: the probe's citation case passes.
- [x] 2.2 `guidelines/MapRendering.why.md`: add the `## §4 Render Coalescing / Throttling` anchor carrying the
      same provenance (issue #124, the 0.11 s baseline, the `1 - 4.7/240 - 0.10 = 0.88` derivation). Verify: the
      companion case passes and the base document still carries the follow rule.
- [x] 2.3 Re-run the probe: `tests=3 failures=0` (`evidence/green-after-fix.xml`, `evidence/green-after-fix.log`).
- [x] 2.4 Record the row's post-fix reading: the `normative-purity` row prints no `MapRendering`/`issue` violation
      (`evidence/sensor-after-fix.log`).

## 3. Verification

- [x] 3.1 The structural checks the gate maps for a `guidelines/**` delta run green on the change
      (`evidence/struct-checks.log`).
- [x] 3.2 `bash tools/loop/evidence-check.sh <the change dir> --root .` reports no refusal
      (`evidence/evidence-check.log`).
- [x] 3.3 The gate runs once over the completed change (`evidence/gate.log`).
