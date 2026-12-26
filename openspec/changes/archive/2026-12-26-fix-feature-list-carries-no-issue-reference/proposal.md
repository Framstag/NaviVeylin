# `guidelines/FeatureList.md` carries no tracker provenance

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `d95c20884a` (2026-12-26). The `doc-context` row's
`normative-purity` scope reports, one condition per `(document, token)`:

```
$ SENSORS_ROW='{"scope":"normative-purity"}' SENSORS_THRESHOLD=1 SENSORS_ROOT=. \
    bash tools/sensors/metrics/doc-context.sh 2>/dev/null | grep '"document":"FeatureList"'
{"document":"FeatureList","token":"issue","fingerprint":"b4a48cd069dcc96aebb09166bddef9be9e4ddb5bab9e1fc47c89d238f5998edc","measurement":"158","verdict":"violation","baseline":"","title":"the normative document carries rationale or procedure","claim":"guidelines/FeatureList.md line 158 carries a issue the normative layer must not hold — move it into guidelines/FeatureList.why.md or guidelines/FeatureList.recipes.md"}
{"document":"FeatureList","token":"issue","fingerprint":"b4a48cd069dcc96aebb09166bddef9be9e4ddb5bab9e1fc47c89d238f5998edc","measurement":"181","verdict":"violation","baseline":"","title":"the normative document carries rationale or procedure","claim":"guidelines/FeatureList.md line 181 carries a issue the normative layer must not hold — move it into guidelines/FeatureList.why.md or guidelines/FeatureList.recipes.md"}
```

The item's recorded measurement was line 158; the census prints one line per occurrence:

```
$ tools/look.sh 'issue #' --path guidelines/FeatureList.md
LOOK: 2 matches in 1 files of .../guidelines/FeatureList.md for 'issue #'
guidelines/FeatureList.md:158, :181
```

**Root cause, one sentence.** `guidelines/FeatureList.md` states two rules beside the tracker issue that
motivated each — `(issue #926)` on the classification's pending/stale states and `(issue #914)` on the gate
child's classification step — so the normative layer carries provenance the requirement `documentation-ownership`
"A guideline document carries one kind of text" sends to a companion.

**The red test** (`evidence/red-probe.sh`, `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`). Three cases
over the two files; two red on HEAD (`tests=3 failures=2`), green after the fix (`tests=3 failures=0`):

| case | HEAD | after |
|---|---|---|
| `docpurity#theFeatureListDocumentHoldsNoIssueCitation` | fail — 2 `issue #N` sites | pass — 0 |
| `docpurity#theMovedProvenanceIsInTheRecipesCompanion` | fail — neither moved number is in the companion | pass |
| `docpurity#theRulerFindsAnIssueReference` | pass (counter-case: the ruler matches a synthetic sample) | pass |

**Owning capability and guideline section.** `openspec/specs/documentation-ownership/spec.md`, "A guideline
document carries one kind of text" (its scenario "A rule sits in the normative layer and its rationale in the
companion", case `layers#aRuleIsNormativeAndItsRationaleIsACompanion`); the declared sensor row's recipes are
`guidelines/BacklogTooling.recipes.md` §9.

**Surface, counted before the plan** (HEAD):

```
$ tools/look.sh 'issue #' --path guidelines/FeatureList.md
LOOK: 2 matches in 1 files of .../guidelines/FeatureList.md for 'issue #'
```

surface: 2 sites in 1 normative document (2 edited lines), plus 1 companion section in
`guidelines/FeatureList.recipes.md` receiving the moved provenance — the census above.

## What Changes

- `guidelines/FeatureList.md`: the two `issue #N` references are removed — line 158 (`#926`) together with the
  dated conflation bound to it (`until 2026-11-15`), and line 181 (`#914`). Every rule's statement and refusal
  path is unchanged.
- `guidelines/FeatureList.recipes.md`: the two issue references and the date are recorded under the matching
  `## §4 The classification is the only human judgement…` anchor, where the companion already keeps this
  document's provenance (`issue #101`, `issue #103`).

## Impact

Documentation only — `guidelines/FeatureList.md` and `guidelines/FeatureList.recipes.md`. No compiled file is
touched, so no Gradle task exists for the delta and the structural checks stand in (`tools/check-doc-routes.sh`,
`tools/check-rule-routes.sh`, `tools/check-doc-values.sh`, `tools/check-openspec-hygiene.sh`). **Additive, not
breaking**: no rule statement, rule name or section number changes; the normative document only loses text its
companion keeps.
