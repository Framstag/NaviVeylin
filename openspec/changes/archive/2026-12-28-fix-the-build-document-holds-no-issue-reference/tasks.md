# Tasks

Reference: `proposal.md` for the condition and the surface, `design.md` for the fix. `skip_specs: true` (see
`.openspec.yaml`) — the change edits no requirement; it satisfies `documentation-ownership` "A guideline document
carries one kind of text".

The change touches no compiled file, so no Gradle task exists here: the structural checks that stand in are the
checks the gate maps for a `guidelines/**` delta, plus the change's own probe.

## 1. Red case

- [x] 1.1 Write `evidence/red-probe.sh` with three cases —
      `docpurity#theBuildDocumentCarriesNoIssueReference`,
      `docpurity#theComparisonRuleSurvivesInTheBuildDocument` and
      `docpurity#theRationaleCompanionCarriesTheProvenance` — and run it on the base content. Verify:
      `tests=3 failures=2`, the two failures named (3 issue citations; no `Build.why.md`), the counter-case green
      (`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`).
      *(spec: documentation-ownership, "A guideline document carries one kind of text")*
- [x] 1.2 Record the row's own reading beside it: on the base content the sensor prints two `Build`/`issue`
      violations (lines 148, 162). Verify: the two lines the row prints are the two the probe's citation case
      counted (`evidence/sensor-on-HEAD.log`).

## 2. Move the provenance

- [x] 2.1 `guidelines/Build.md`: drop `(issue #781, issue #779)` from line 148 and `(issue #1181)` from line 162 —
      leaving every rule statement and refusal path intact. Verify: the probe's citation case passes.
- [x] 2.2 `guidelines/Build.why.md`: create the companion with `## §3 Commands reference`, carrying the same
      provenance (#781, #779 and #1181). Verify: the companion case passes and the base document still carries
      the comparison rule.
- [x] 2.3 Re-run the probe: `tests=3 failures=0` (`evidence/green-after-fix.xml`, `evidence/green-after-fix.log`).
- [x] 2.4 Record the row's post-fix reading: the `normative-purity` row prints no `Build`/`issue` violation
      (`evidence/sensor-after-fix.log`).

## 3. Verification

- [x] 3.1 The structural checks the gate maps for a `guidelines/**` delta run green on the change
      (`evidence/struct-checks.log`).
- [x] 3.2 `bash tools/loop/evidence-check.sh <the change dir> --root .` reports no refusal
      (`evidence/evidence-check.log`).
- [x] 3.3 The gate runs once over the completed change (`evidence/gate.log`).
