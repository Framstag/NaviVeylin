# `guidelines/FeatureList.md` carries no measured figure

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `cc26c5f973a768ca1dae68dc67a367be335796cf` (2026-12-26). The
`doc-context` row's `normative-purity` scope reports, one condition per `(document, token)`:

```
$ SENSORS_ROW='{"scope":"normative-purity"}' SENSORS_THRESHOLD=1 SENSORS_ROOT=. \
    bash tools/sensors/metrics/doc-context.sh 2>/dev/null | grep '"document":"FeatureList"'
{"document":"FeatureList","token":"[REDACTED:API key param]","fingerprint":"b4a48cd069dcc96aebb09166bddef9be9e4ddb5bab9e1fc47c89d238f5998edc","measurement":"158","verdict":"violation","baseline":"","title":"the normative document carries rationale or procedure","claim":"guidelines/FeatureList.md line 158 carries a issue the normative layer must not hold — move it into guidelines/FeatureList.why.md or guidelines/FeatureList.recipes.md"}
{"document":"FeatureList","token":"[REDACTED:API key param]","fingerprint":"b4a48cd069dcc96aebb09166bddef9be9e4ddb5bab9e1fc47c89d238f5998edc","measurement":"181","verdict":"violation","baseline":"","title":"the normative document carries rationale or procedure","claim":"guidelines/FeatureList.md line 181 carries a issue the normative layer must not hold — move it into guidelines/FeatureList.why.md or guidelines/FeatureList.recipes.md"}
{"document":"FeatureList","token":"[REDACTED:API key param]","fingerprint":"6a685084a24d377a91b445a572b15c84e7adbab683536220ef401890843409f9","measurement":"185","verdict":"violation","baseline":"","title":"the normative document carries rationale or procedure","claim":"guidelines/FeatureList.md line 185 carries a measured the normative layer must not hold — move it into guidelines/FeatureList.why.md or guidelines/FeatureList.recipes.md"}
```

This change owns **only the `measured` condition**, fingerprint `6a685084…`, filed as the tracker item #1698.
The two `issue #N` conditions (fingerprint `b4a48cd0…`, lines 158 and 181) are other items and are left where
they stand.

The item's recorded measurement is line 185 — the one `measured` occurrence — and the census prints one line
per site:

```
$ tools/look.sh '\(measured [0-9]' --path guidelines/FeatureList.md
LOOK: 1 matches in 1 files of .../guidelines/FeatureList.md for '\(measured [0-9]'
LOOK-FILE: guidelines/FeatureList.md 1
guidelines/FeatureList.md:185:either `comm` set or of either count reds them (measured 2026-11-20, `tools/tests/gen-feature-list-mutations.json`
```

**Root cause, one sentence.** `guidelines/FeatureList.md` §4 carries the dated measurement that proved its
classification split — the closing rationale paragraph at `guidelines/FeatureList.md:183–192`, whose
`(measured 2026-11-20, …)` figure at `:185` is the site — so the normative layer holds the one kind of text
the requirement `documentation-ownership` "A normative document carries no rationale and no procedure"
(`openspec/specs/documentation-ownership/spec.md:642`) sends to the `.why.md` companion.

**The red test** (`evidence/red-probe.sh`, `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`). Three cases
over the two files; two red on HEAD (`tests=3 failures=2`), green after the fix (`tests=3 failures=0`):

| case | HEAD | after |
|---|---|---|
| `docpurity#theFeatureListDocumentCarriesNoMeasuredFigure` | fail — 1 `(measured YYYY-` site | pass — 0 |
| `docpurity#theMovedMeasurementIsInTheWhyCompanion` | fail — `FeatureList.why.md` absent | pass |
| `docpurity#theRuleStatementStaysInTheBaseDocument` | pass (counter-case: the §4 rule bullet stays) | pass |

**Owning capability and guideline section.** `openspec/specs/documentation-ownership/spec.md`, "A guideline
document carries one kind of text" (`:561`); the condition itself is the declared `normative-purity` row under
"A normative document carries no rationale and no procedure" (`:642`), and the row's recipes are
`guidelines/BacklogTooling.recipes.md` §9 — the route this change prints.

**Surface, counted before the plan** (HEAD):

```
$ tools/look.sh '\(measured [0-9]' --path guidelines/FeatureList.md
LOOK: 1 matches in 1 files of .../guidelines/FeatureList.md for '\(measured [0-9]'
```

surface: 1 site in 1 normative document (10 edited lines — the rationale paragraph
`guidelines/FeatureList.md:183–192` moved whole), 1 new companion document `guidelines/FeatureList.why.md` with
its `## §4` anchor, and 1 header sentence at `guidelines/FeatureList.md:6` retargeted to name the companion.
The census command above is `tools/look.sh '\(measured [0-9]' --path guidelines/FeatureList.md`.

## What Changes

- `guidelines/FeatureList.md`: the ten-line rationale paragraph that held the `(measured 2026-11-20, …)` figure is
  removed, and the header sentence at `guidelines/FeatureList.md:6` is retargeted to name the companion. No rule
  statement, rule name or section number changes.
- `guidelines/FeatureList.why.md`: created, holding the paragraph under a `## §4` anchor naming the section it
  explains.

## Impact

Documentation only — `guidelines/FeatureList.md` and `guidelines/FeatureList.why.md`. No compiled file is touched, so
no Gradle task exists for the delta and the structural checks stand in (`tools/check-doc-routes.sh`,
`tools/check-rule-routes.sh`, `tools/check-doc-values.sh`, `tools/check-openspec-hygiene.sh`). **Additive, not
breaking**: the normative document only loses text its companion keeps.
