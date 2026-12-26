# `guidelines/DesignNative.md` carries no tracker provenance

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `d95c20884a` (2026-12-26). The `doc-context` row's
`normative-purity` scope reports, one condition per `(document, token)`:

```
$ SENSORS_ROW='{"scope":"normative-purity"}' SENSORS_THRESHOLD=1 SENSORS_ROOT=. \
    bash tools/sensors/metrics/doc-context.sh 2>/dev/null | grep '"document":"DesignNative"'
{"document":"DesignNative","token":"issue","fingerprint":"a89a593c63e43670e479e6cbfd37f570378cd2e5c164d71acde42922fc6f5874","measurement":"167","verdict":"violation","baseline":"","title":"the normative document carries rationale or procedure","claim":"guidelines/DesignNative.md line 167 carries a issue the normative layer must not hold — move it into guidelines/DesignNative.why.md or guidelines/DesignNative.recipes.md"}
```

**Root cause, one sentence.** `guidelines/DesignNative.md` §5b states the basemap-scan-format rule and closes its
refusal path with the tracker issue that motivated it — the single `issue #N` reference at line 167 — so the
normative layer carries provenance the requirement `documentation-ownership` "A normative document carries no
rationale and no procedure" sends to the `.why.md` companion.

**The red test** (`evidence/red-probe.sh`, `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`). Three cases
over the two files; two red on HEAD (`tests=3 failures=2`), green after the fix (`tests=3 failures=0`):

| case | HEAD | after |
|---|---|---|
| `docpurity#theDesignNativeDocumentCarriesNoIssueReference` | fail — 1 `issue #N` site | pass — 0 |
| `docpurity#theMovedProvenanceIsInTheWhyCompanion` | fail — none of the moved numbers is in the companion | pass |
| `docpurity#theBasemapExemptionRuleStays` | pass (counter-case: the rule statement is on HEAD and stays) | pass |

**Owning capability and guideline section.** `openspec/specs/documentation-ownership/spec.md`, "A normative
document carries no rationale and no procedure" (its scenario "A measurement inside a rule is a condition", case
`layers#aFigureInANormativeDocumentIsACondition`); the declared sensor row's recipes are
`guidelines/BacklogTooling.recipes.md` §9.

**Surface, counted before the plan** (HEAD):

```
$ tools/look.sh 'issue #' --path guidelines/DesignNative.md
LOOK: 1 matches in 1 files of .../guidelines/DesignNative.md for 'issue #'
```

surface: 1 site in 1 normative document (1 edited line), plus 1 companion section in
`guidelines/DesignNative.why.md` receiving the moved provenance — the census above.

## What Changes

- `guidelines/DesignNative.md`: the single `issue #N` reference is removed from §5b's rule statement — line 167
  (`issue #716`, bound to the change name `fix-basemap-scan-format`). The rule's statement and refusal path are
  unchanged.
- `guidelines/DesignNative.why.md`: the moved provenance is recorded under the matching `## §5b` anchor.

## Impact

Documentation only — `guidelines/DesignNative.md` and `guidelines/DesignNative.why.md`. No compiled file is
touched, so no Gradle task exists for the delta and the structural checks stand in (`tools/check-doc-routes.sh`,
`tools/check-rule-routes.sh`, `tools/check-doc-values.sh`, `tools/check-openspec-hygiene.sh`). **Additive, not
breaking**: no rule statement, rule name or section number changes; the normative document only loses text its
companion keeps. Rollback: `git revert` of the one commit restores the reference.
