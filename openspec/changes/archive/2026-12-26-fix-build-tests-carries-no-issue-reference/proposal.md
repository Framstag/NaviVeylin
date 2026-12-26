# `guidelines/BuildTests.md` carries no tracker provenance

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `d95c20884a1f236167dbd038af60dc6c12fb387a` (2026-12-26). The
`doc-context` row's `normative-purity` scope reports, one condition per `(document, token)`:

```
$ SENSORS_ROW='{"scope":"normative-purity"}' SENSORS_THRESHOLD=1 SENSORS_ROOT=. \
    bash tools/sensors/metrics/doc-context.sh 2>/dev/null | grep '"document":"BuildTests"'
{"document":"BuildTests","token":"issue","fingerprint":"e70434e7899be97140cd4bd08670c1f6f7cafac4dfe515b6017a8c3aaec09dd9","measurement":"23","verdict":"violation","baseline":"","title":"the normative document carries rationale or procedure","claim":"guidelines/BuildTests.md line 23 carries a issue the normative layer must not hold — move it into guidelines/BuildTests.why.md or guidelines/BuildTests.recipes.md"}
{"document":"BuildTests","token":"issue","fingerprint":"e70434e7899be97140cd4bd08670c1f6f7cafac4dfe515b6017a8c3aaec09dd9","measurement":"242","verdict":"violation","baseline":"","title":"the normative document carries rationale or procedure","claim":"guidelines/BuildTests.md line 242 carries a issue the normative layer must not hold — move it into guidelines/BuildTests.why.md or guidelines/BuildTests.recipes.md"}
```

The item's recorded measurement is line 23 — the first occurrence — and the census prints one line per
occurrence:

```
$ tools/look.sh 'issue #' --path guidelines/BuildTests.md
LOOK: 2 matches in 1 files of .../guidelines/BuildTests.md for 'issue #'
LOOK-FILE: guidelines/BuildTests.md 2
```

**Root cause, one sentence.** `guidelines/BuildTests.md` states two rules beside the tracker issue that
motivated each — `issue #1340` at `guidelines/BuildTests.md:23` and `issue #887` at `:242` — so the normative
layer carries provenance the requirement `documentation-ownership` "A normative document carries no rationale
and no procedure" sends to the `.why.md` companion.

**The red test** (`evidence/red-probe.sh`, `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`). Three cases
over the two files; two red on HEAD (`tests=3 failures=2`), green after the fix (`tests=3 failures=0`):

| case | HEAD | after |
|---|---|---|
| `docpurity#theBuildTestsDocumentCarriesNoIssueReference` | fail — 2 `issue #N` sites | pass — 0 |
| `docpurity#theMovedProvenanceIsInTheWhyCompanion` | fail — neither number is in the companion | pass |
| `docpurity#theWhyCompanionMayCarryProvenance` | pass (counter-case: the companion already carries `issue #217`) | pass |

**Owning capability and guideline section.** `openspec/specs/documentation-ownership/spec.md`, "A guideline
document carries one kind of text" (its scenario "A rule sits in the normative layer and its rationale in the
companion", case `layers#aRuleIsNormativeAndItsRationaleIsACompanion`); the condition itself is the declared
`normative-purity` row under "A normative document carries no rationale and no procedure", and the row's
recipes are `guidelines/BacklogTooling.recipes.md` §9.

**Surface, counted before the plan** (HEAD):

```
$ tools/look.sh 'issue #' --path guidelines/BuildTests.md
LOOK: 2 matches in 1 files of .../guidelines/BuildTests.md for 'issue #'
```

surface: 2 sites in 1 normative document (2 edited lines), plus 2 companion sections in
`guidelines/BuildTests.why.md` receiving the moved provenance — the census above.

## What Changes

- `guidelines/BuildTests.md`: the two `issue #N` references are removed from the rule statements —
  `guidelines/BuildTests.md:23` (`#1340`) and `:242` (`#887`). Every rule's statement and refusal path is
  unchanged.
- `guidelines/BuildTests.why.md`: the two references are recorded under the matching `## §6` and `## §6i`
  anchors, where the base document's own trailing pointer already sends the reader.

## Impact

Documentation only — `guidelines/BuildTests.md` and `guidelines/BuildTests.why.md`. No compiled file is
touched, so no Gradle task exists for the delta and the structural checks stand in
(`tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-doc-values.sh`,
`tools/check-openspec-hygiene.sh`). **Additive, not breaking**: no rule statement, rule name or section number
changes; the normative document only loses text its companion keeps.
