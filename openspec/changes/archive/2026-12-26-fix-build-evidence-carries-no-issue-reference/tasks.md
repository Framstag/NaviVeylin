# Tasks

Reference: `proposal.md` for the condition and the surface, `design.md` for the move's rules. `skip_specs: true`
(see `.openspec.yaml`) — the change edits no requirement; it satisfies `documentation-ownership` "A guideline
document carries one kind of text" by moving provenance out of the normative document.

The change touches no compiled file, so no Gradle task exists here: the structural checks that stand in are
`bash tools/check-doc-routes.sh`, `bash tools/check-rule-routes.sh`, `bash tools/check-doc-values.sh` and
`bash tools/check-openspec-hygiene.sh` on the repository, mapped for `*.md` by `tools/loop/loop.conf`'s
`LOOP_GATE_SUITES`, plus the change's own probe.

## 1. Red case

- [x] 1.1 Write `evidence/red-probe.sh` with three cases — `docpurity#theEvidenceDocumentCarriesNoIssueReference`,
      `docpurity#theMovedProvenanceIsInTheWhyCompanion` and `docpurity#theWhyCompanionMayCarryProvenance` (the
      counter-case) — and run it on the base content. Verify: `tests=3 failures=2`, the two failures named with
      their messages (6 `issue #N` sites in the base; none of the six numbers in the companion) and the
      counter-case green (`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`).
      *(spec: documentation-ownership, "A guideline document carries one kind of text")*
- [x] 1.2 Record the row's own reading beside it: on the base content the sensor prints one violation per
      occurrence (lines 82, 143, 153, 154, 170, 257) at fingerprint
      `07384a7e704c28245affe9d5df480cdebc479eccb2e75e4e8c5668f47123baa3`, and
      `tools/look.sh 'issue #' --path guidelines/BuildEvidence.md` prints `LOOK: 6 matches in 1 files`. Verify:
      the probe's six sites equal the row's occurrences.
- [x] 1.3 Record the post-fix reading: `evidence/sensor-after-fix.log` carries the row's scope with no
      `"document":"BuildEvidence"` violation for the `issue` token.

## 2. Move the provenance

- [x] 2.1 `guidelines/BuildEvidence.md`: remove the six `issue #N` references and the two dated measurements
      bound to them, and nothing else (lines 82, 143, 153, 154, 170, 257). Verify: the probe's
      `docpurity#theEvidenceDocumentCarriesNoIssueReference` passes (0 sites).
- [x] 2.2 `guidelines/BuildEvidence.why.md`: record the six references and their two dates under the matching
      `## §4b`, `## §4d` and `## §4f` anchors. Verify: the probe's
      `docpurity#theMovedProvenanceIsInTheWhyCompanion` passes and the counter-case stays green.
- [x] 2.3 `AGENTS.md`: re-state the routing row's size range for the lettered `BuildEvidence.md` sections
      (1.7–6.7 kB → 1.7–6.5 kB). Verify: `bash tools/check-doc-routes.sh` exits 0.

## 3. Completion

- [x] 3.1 Run the probe again on the changed tree. Verify: `tests=3 failures=0` (`evidence/green-after-fix.xml`,
      `evidence/green-after-fix.log`).
- [x] 3.2 Run the structural checks the gate's plan names for the delta and repair each refusal. Verify:
      `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-doc-values.sh` and
      `tools/check-openspec-hygiene.sh` all exit 0 (`evidence/struct-checks.log`).
- [x] 3.3 `bash tools/loop/evidence-check.sh openspec/changes/fix-build-evidence-carries-no-issue-reference --root .`
      and fix what it reports. Verify: exit 0 (`evidence/evidence-check.log`).
