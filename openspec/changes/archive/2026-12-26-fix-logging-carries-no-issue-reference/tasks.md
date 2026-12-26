# Tasks

Reference: `proposal.md` for the condition and the surface, `design.md` for the move's rules. `skip_specs: true`
(see `.openspec.yaml`) — the change edits no requirement; it satisfies `documentation-ownership` "A guideline
document carries one kind of text" by moving provenance out of the normative document.

The change touches no compiled file, so no Gradle task exists here: the structural checks that stand in are
`bash tools/check-doc-routes.sh`, `bash tools/check-rule-routes.sh`, `bash tools/check-doc-values.sh` and
`bash tools/check-openspec-hygiene.sh` on the repository, plus the change's own probe.

## 1. Red case

- [x] 1.1 Write `evidence/red-probe.sh` with three cases —
      `docpurity#theLoggingDocumentHoldsNoIssueCitation`,
      `docpurity#theMovedProvenanceIsInTheRecipesCompanion` and
      `docpurity#theRulerFindsAnIssueReference` (the counter-case) — and run it on the base content. Verify:
      `tests="3" failures="2"`, the two failures named with their messages (1 `issue #N` site in the base; the
      moved number absent from the companion) and the counter-case green (`evidence/red-on-HEAD.xml`,
      `evidence/red-on-HEAD.log`).
- [x] 1.2 Record the row's own reading beside it: on the base content the sensor prints one `issue` violation at
      `guidelines/Logging.md:81` (fingerprint
      `1a04050921ea31b3733f7ff262fb812ba84c97acf3df939c0fc12c905048dfba`), and
      `tools/look.sh 'issue #' --path guidelines/Logging.md` prints `LOOK: 1 matches in 1 files`. Verify: the
      probe's one site equals the row's occurrence.
- [x] 1.3 Record the post-fix reading: `evidence/sensor-after-fix.log` carries the row's scope with no
      `"document":"Logging"` violation for the `issue` token.

## 2. Move the provenance

- [x] 2.1 `guidelines/Logging.md`: remove the `(issue #907)` provenance clause from the section-2 rule sentence.
      Verify: the probe's `theLoggingDocumentHoldsNoIssueCitation` passes.
- [x] 2.2 `guidelines/Logging.recipes.md`: record the moved provenance under the `Native log integration
      (NaviVeylin side)` anchor. Verify: the probe's `theMovedProvenanceIsInTheRecipesCompanion` passes.

## 3. Verify

- [x] 3.1 Run the change's own probe on the fixed tree. Verify: `tests="3" failures="0"`
      (`evidence/green-after-fix.xml`, `evidence/green-after-fix.log`).
- [x] 3.2 Run the structural checks the gate's plan names for the delta and repair each refusal. Verify:
      `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-doc-values.sh` and
      `tools/check-openspec-hygiene.sh` all exit 0 (`evidence/struct-checks.log`).
- [x] 3.3 `bash tools/loop/evidence-check.sh openspec/changes/fix-logging-carries-no-issue-reference --root .`
      and fix what it reports. Verify: exit 0 (`evidence/evidence-check.log`).
