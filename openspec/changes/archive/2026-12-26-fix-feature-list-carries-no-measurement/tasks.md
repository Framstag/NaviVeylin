# Tasks

Reference: `proposal.md` for the condition and the surface, `design.md` for the move's rules. `skip_specs: true`
(see `.openspec.yaml`) — the change edits no requirement; it satisfies `documentation-ownership` "A guideline
document carries one kind of text" by moving a dated measurement out of the normative document.

The change touches no compiled file, so no Gradle task exists here: the structural checks that stand in are
`bash tools/check-doc-routes.sh`, `bash tools/check-rule-routes.sh`, `bash tools/check-doc-values.sh` and
`bash tools/check-openspec-hygiene.sh` on the repository, plus the change's own probe.

## 1. Red case

- [x] 1.1 Write `evidence/red-probe.sh` with three cases —
      `docpurity#theFeatureListDocumentCarriesNoMeasuredFigure`,
      `docpurity#theMovedMeasurementIsInTheWhyCompanion` and
      `docpurity#theRuleStatementStaysInTheBaseDocument` (the counter-case) — and run it against the base content.
      Verify: `tests="3" failures="2"`, the two failures named with their messages (1 `(measured YYYY-` site in the
      base; `FeatureList.why.md` absent) and the counter-case green (`evidence/red-on-HEAD.xml`,
      `evidence/red-on-HEAD.log`).
- [x] 1.2 Record the row's own reading beside it: on the base content the sensor prints one `measured` violation at
      `guidelines/FeatureList.md:185` (fingerprint
      `6a685084a24d377a91b445a572b15c84e7adbab683536220ef401890843409f9`), and
      `tools/look.sh '\(measured [0-9]' --path guidelines/FeatureList.md` prints `LOOK: 1 matches in 1 files`.
      Verify: the probe's one site equals the row's occurrence.
- [x] 1.3 Record the post-fix reading: `evidence/sensor-after-fix.log` carries the row's scope with no
      `"document":"FeatureList"` violation for the `measured` token.

## 2. Move the measurement

- [x] 2.1 `guidelines/FeatureList.md`: remove the rationale paragraph that holds the measurement and retarget the
      header sentence to name the companion. Verify: the probe's
      `docpurity#theFeatureListDocumentCarriesNoMeasuredFigure` passes (0 sites) and the counter-case stays green.
- [x] 2.2 `guidelines/FeatureList.why.md`: create the companion and record the paragraph under a `## §4` anchor
      naming the section it explains. Verify: the probe's
      `docpurity#theMovedMeasurementIsInTheWhyCompanion` passes.

## 3. Completion

- [x] 3.1 Run the probe again on the changed tree. Verify: `tests="3" failures="0"`
      (`evidence/green-after-fix.xml`, `evidence/green-after-fix.log`).
- [x] 3.2 Run the structural checks the gate's plan names for the delta and repair each refusal. Verify:
      `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-doc-values.sh` and
      `tools/check-openspec-hygiene.sh` all exit 0 (`evidence/struct-checks.log`).
- [x] 3.3 Run `bash tools/loop/evidence-check.sh <change-dir> --root .` from the change root. Verify:
      `evidence-check: PASS` (`evidence/evidence-check.log`).
