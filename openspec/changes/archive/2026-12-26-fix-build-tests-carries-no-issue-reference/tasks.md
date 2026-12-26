# Tasks

Reference: `proposal.md` for the condition and the surface, `design.md` for the move's rules. `skip_specs: true`
(see `.openspec.yaml`) — the change edits no requirement; it satisfies `documentation-ownership` "A guideline
document carries one kind of text" by moving provenance out of the normative document.

The change touches no compiled file, so no Gradle task exists here: the structural checks that stand in are
`bash tools/check-doc-routes.sh`, `bash tools/check-rule-routes.sh`, `bash tools/check-doc-values.sh` and
`bash tools/check-openspec-hygiene.sh` on the repository, plus the change's own probe.

## 1. Red case

- [x] 1.1 Write `evidence/red-probe.sh` with three cases —
      `docpurity#theBuildTestsDocumentCarriesNoIssueReference`,
      `docpurity#theMovedProvenanceIsInTheWhyCompanion` and `docpurity#theWhyCompanionMayCarryProvenance` (the
      counter-case) — and run it on the base content. Verify: `tests=3 failures=2`, the two failures named with
      their messages (2 `issue #N` sites in the base; neither number in the companion) and the counter-case green
      (`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`).
- [x] 1.2 Record the row's own reading beside it: on the base content the sensor prints one violation per
      occurrence (`guidelines/BuildTests.md:23` and `:242`) at fingerprint
      `e70434e7899be97140cd4bd08670c1f6f7cafac4dfe515b6017a8c3aaec09dd9`, and
      `tools/look.sh 'issue #' --path guidelines/BuildTests.md` prints `LOOK: 2 matches in 1 files`. Verify: the
      probe's two sites equal the row's occurrences.
- [x] 1.3 Record the post-fix reading: `evidence/sensor-after-fix.log` carries the row's scope with no
      `"document":"BuildTests"` violation for the `issue` token.

## 2. Move the provenance

- [x] 2.1 `guidelines/BuildTests.md`: remove the two `issue #N` references and nothing else
      (`guidelines/BuildTests.md:23`, `:242`). Verify: the probe's
      `docpurity#theBuildTestsDocumentCarriesNoIssueReference` passes (0 sites).
- [x] 2.2 `guidelines/BuildTests.why.md`: record the two references under the matching `## §6` and `## §6i`
      anchors. Verify: the probe's `docpurity#theMovedProvenanceIsInTheWhyCompanion` passes and the counter-case
      stays green.

## 3. Completion

- [x] 3.1 Run the probe again on the changed tree. Verify: `tests=3 failures=0`
      (`evidence/green-after-fix.xml`, `evidence/green-after-fix.log`).
- [x] 3.2 Run the structural checks the gate's plan names for the delta and repair each refusal. Verify:
      `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-doc-values.sh` and
      `tools/check-openspec-hygiene.sh` all exit 0 (`evidence/struct-checks.log`).
- [x] 3.3 Run `bash tools/loop/evidence-check.sh <change-dir> --root .` from the change root. Verify:
      `evidence-check: PASS` (`evidence/evidence-check.log`).
