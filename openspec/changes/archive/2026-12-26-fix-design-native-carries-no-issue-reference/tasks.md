# Tasks

Reference: `proposal.md` for the condition and the surface, `design.md` for the move's rules. `skip_specs: true`
(see `.openspec.yaml`) — the change edits no requirement; it satisfies `documentation-ownership` "A normative
document carries no rationale and no procedure" by moving provenance out of the normative document.

The change touches no compiled file, so no Gradle task exists here: the structural checks that stand in are
`bash tools/check-doc-routes.sh`, `bash tools/check-rule-routes.sh`, `bash tools/check-doc-values.sh` and
`bash tools/check-openspec-hygiene.sh` on the repository, mapped for `*.md` by `tools/loop/loop.conf`'s
`LOOP_GATE_SUITES`, plus the change's own probe.

## 1. Red case

- [x] 1.1 Write `evidence/red-probe.sh` with three cases —
      `docpurity#theDesignNativeDocumentCarriesNoIssueReference`,
      `docpurity#theMovedProvenanceIsInTheWhyCompanion` and `docpurity#theBasemapExemptionRuleStays` (the
      counter-case) — and run it on the base content. Verify: `tests=3 failures=2`, the two failures named with
      their messages (1 `issue #N` site in the base; none of the moved numbers in the companion) and the
      counter-case green (`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`).
      *(spec: documentation-ownership, "A normative document carries no rationale and no procedure")*
- [x] 1.2 Record the row's own reading beside it: on the base content the sensor prints one violation for the
      `issue` token at line 167, fingerprint
      `a89a593c63e43670e479e6cbfd37f570378cd2e5c164d71acde42922fc6f5874`, and
      `tools/look.sh 'issue #' --path guidelines/DesignNative.md` prints `LOOK: 1 matches in 1 files`. Verify:
      the probe's site count equals the row's occurrence count.
- [x] 1.3 Record the post-fix reading: `evidence/sensor-after-fix.log` carries the row's scope with no
      `"document":"DesignNative"` violation for the `issue` token.

## 2. Move the provenance

- [x] 2.1 `guidelines/DesignNative.md`: remove the one `issue #N` reference and the change name bound to it, and
      nothing else (line 167). Verify: the probe's
      `docpurity#theDesignNativeDocumentCarriesNoIssueReference` passes (0 sites).
- [x] 2.2 `guidelines/DesignNative.why.md`: record the reference under the matching `## §5b` anchor. Verify: the
      probe's `docpurity#theMovedProvenanceIsInTheWhyCompanion` passes and the counter-case stays green.

## 3. Completion

- [x] 3.1 Run the probe again on the changed tree. Verify: `tests=3 failures=0` (`evidence/green-after-fix.xml`,
      `evidence/green-after-fix.log`).
- [x] 3.2 Run the structural checks the gate's plan names for the delta and repair each refusal. Verify:
      `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-doc-values.sh` and
      `tools/check-openspec-hygiene.sh` all exit 0 (`evidence/struct-checks.log`).
- [x] 3.3 `bash tools/loop/evidence-check.sh openspec/changes/fix-design-native-carries-no-issue-reference --root .`
      and fix what it reports. Verify: exit 0 (`evidence/evidence-check.log`).
