# Tasks

Reference: `proposal.md` for the condition and the surface, `design.md` for the move's rules. `skip_specs: true`
(see `.openspec.yaml`) — the change edits no requirement; it satisfies `documentation-ownership` "A guideline
document carries one kind of text" by moving provenance out of the normative document.

The change touches no compiled file, so no Gradle task exists here: the structural checks that stand in are
`bash tools/check-doc-routes.sh`, `bash tools/check-rule-routes.sh`, `bash tools/check-doc-values.sh` and
`bash tools/check-openspec-hygiene.sh` on the repository, mapped for `*.md` by `tools/loop/loop.conf`'s
`LOOP_GATE_SUITES`, plus the change's own probe.

## 1. Red case

- [x] 1.1 Write `evidence/red-probe.sh` with three cases — `docpurity#theFeatureListDocumentHoldsNoIssueCitation`,
      `docpurity#theMovedProvenanceIsInTheRecipesCompanion` and `docpurity#theRulerFindsAnIssueReference` (the
      counter-case) — and run it on the base content. Verify: `tests=3 failures=2`, the two failures named with
      their messages (2 `issue #N` sites in the base; neither moved number in the companion) and the counter-case
      green (`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`).
      *(spec: documentation-ownership, "A guideline document carries one kind of text")*
- [x] 1.2 Record the row's own reading beside it: on the base content the sensor prints one violation per
      occurrence (lines 158 and 181) at fingerprint
      `b4a48cd069dcc96aebb09166bddef9be9e4ddb5bab9e1fc47c89d238f5998edc`, and
      `tools/look.sh 'issue #' --path guidelines/FeatureList.md` prints `LOOK: 2 matches in 1 files`. Verify: the
      probe's two sites equal the row's occurrences.
- [x] 1.3 Record the post-fix reading: `evidence/sensor-after-fix.log` carries the row's scope with no
      `"document":"FeatureList"` violation for the `issue` token.

## 2. Move the provenance

- [x] 2.1 `guidelines/FeatureList.md`: remove the two `issue #N` references — line 158 (`#926`) with the dated
      conflation bound to it, and line 181 (`#914`) — leaving every rule statement unchanged.
- [x] 2.2 `guidelines/FeatureList.recipes.md`: record the two references and the date under the matching `## §4`
      anchor, where the companion already keeps this document's provenance.
- [x] 2.3 Re-run `tools/look.sh 'issue #' --path guidelines/FeatureList.md`. Verify: `LOOK: 0 matches`.

## 3. Verify

- [x] 3.1 Run the probe again on the changed tree. Verify: `tests=3 failures=0` (`evidence/green-after-fix.xml`,
      `evidence/green-after-fix.log`).
- [x] 3.2 Run the structural checks the gate's plan names for the delta and repair each refusal. Verify:
      `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-doc-values.sh` and
      `tools/check-openspec-hygiene.sh` all exit 0 (`evidence/struct-checks.log`).
- [x] 3.3 `bash tools/loop/evidence-check.sh openspec/changes/fix-feature-list-carries-no-issue-reference --root .`
      and fix what it reports. Verify: exit 0 (`evidence/evidence-check.log`).
