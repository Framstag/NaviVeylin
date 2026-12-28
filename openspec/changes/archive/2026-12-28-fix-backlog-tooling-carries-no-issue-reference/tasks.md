# Tasks

Reference: `proposal.md` for the condition and the surface, `design.md` for the move's rules. `skip_specs: true`
(see `.openspec.yaml`) — the change edits no requirement; it satisfies `documentation-ownership` "A guideline
document carries one kind of text" by moving provenance out of the normative document.

The change touches no compiled file, so no Gradle task exists here: the structural checks that stand in are
`bash tools/check-doc-routes.sh`, `bash tools/check-rule-routes.sh`, `bash tools/check-doc-values.sh` and
`bash tools/check-openspec-hygiene.sh` on the repository, plus the change's own probe.

## 1. Red case

- [x] 1.1 Write `evidence/red-probe.sh` with three cases —
      `docpurity#theBacklogToolingDocumentCarriesNoIssueReference`,
      `docpurity#theMovedProvenanceIsInTheWhyCompanion` and `docpurity#theWhyCompanionMayCarryProvenance` (the
      counter-case) — and run it on the base content. Verify: `tests=3 failures=2`, the two failures named with
      their messages (3 `issue #N` sites outside fenced blocks in the base; the numbers not in the companion)
      and the counter-case green (`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`).
- [x] 1.2 Record the row's own reading beside it: on the base content the sensor prints three violation lines
      for `BacklogTooling` (`measurement=81`, `152`, `229`, token `issue`, fingerprint
      `0ac6c4d2d3c699b55dffa00bd98064be0db4d669c1dd5a594aae49872d4cbf8a`), and
      `tools/look.sh 'issue #' --path guidelines/BacklogTooling.md` prints `LOOK: 7 matches in 1 files` — the
      three outside the quoted fence are the row's three occurrences. Verify: the probe's 3 sites equal the
      row's 3 occurrences.
- [x] 1.3 Record the post-fix reading: `evidence/sensor-after-fix.log` carries the row's scope with no
      `"document":"BacklogTooling"` violation for the `issue` token.

## 2. Move the provenance

- [x] 2.1 `guidelines/BacklogTooling.md`: remove the `issue #1467`, `issue #751` and `issue #1133` references at
      lines 81, 152 and 229 and nothing else. Verify: the probe's
      `docpurity#theBacklogToolingDocumentCarriesNoIssueReference` passes (0 sites).
- [x] 2.2 `guidelines/BacklogTooling.why.md`: record `#1467` under the `## §9` anchor, and add a
      `## §10 Portability — why` anchor carrying `#751` and a section-11 anchor (`Where an agent runs — why`)
      carrying `#1133`. Verify: the probe's `docpurity#theMovedProvenanceIsInTheWhyCompanion` passes and the
      counter-case stays green.

## 3. Completion

- [x] 3.1 Run the probe again on the changed tree. Verify: `tests=3 failures=0`
      (`evidence/green-after-fix.xml`, `evidence/green-after-fix.log`).
- [x] 3.2 Run the sensor row's scope again. Verify: no `BacklogTooling` violation
      (`evidence/sensor-after-fix.log`).
- [x] 3.3 Run the structural checks the gate's plan names for the delta and repair each refusal. Verify:
      `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-doc-values.sh`,
      `tools/check-todo-references.sh` and `tools/check-openspec-hygiene.sh` all exit 0; the plan's
      `tools/check-gate-coverage.sh` exits 1 on the base's own 22 unnamed paths (unchanged by this delta, the
      gate's base-red) (`evidence/struct-checks.log`).
- [x] 3.4 Run `bash tools/loop/evidence-check.sh <change-dir> --root .` from the change root. Verify:
      `evidence-check: PASS` (`evidence/evidence-check.log`).
- [x] 3.5 Archive the change and run the project's gate once, exactly as the run's configuration states it.
      Verify: the gate's own reading (`evidence/gate.log`).
