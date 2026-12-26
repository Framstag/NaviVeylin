# `guidelines/BuildEvidence.md` carries no tracker provenance

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `7b302adc4` (2026-12-26). The `doc-context` row's
`normative-purity` scope reports, one condition per `(document, token)`:

```
$ SENSORS_ROW='{"scope":"normative-purity"}' SENSORS_THRESHOLD=1 SENSORS_ROOT=. \
    bash tools/sensors/metrics/doc-context.sh 2>/dev/null | grep '"document":"BuildEvidence"'
{"document":"BuildEvidence","token":"issue","fingerprint":"07384a7e704c28245affe9d5df480cdebc479eccb2e75e4e8c5668f47123baa3","measurement":"82","verdict":"violation","baseline":"","title":"the normative document carries rationale or procedure","claim":"guidelines/BuildEvidence.md line 82 carries a issue the normative layer must not hold — move it into guidelines/BuildEvidence.why.md or guidelines/BuildEvidence.recipes.md"}
```

The item's recorded measurement was line 83; the first occurrence stands at line 82 today, and the census
prints one line per occurrence:

```
$ tools/look.sh 'issue #' --path guidelines/BuildEvidence.md
LOOK: 6 matches in 1 files of .../guidelines/BuildEvidence.md for 'issue #'
guidelines/BuildEvidence.md:82, :143, :153, :154, :170, :257
```

**Root cause, one sentence.** `guidelines/BuildEvidence.md` states six rules beside the tracker issue that
motivated each — a `issue #N` reference, twice bound to a dated measurement — so the normative layer carries
provenance the requirement `documentation-ownership` "A guideline document carries one kind of text" sends to
the `.why.md` companion.

**The red test** (`evidence/red-probe.sh`, `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`). Three cases
over the two files; two red on HEAD (`tests=3 failures=2`), green after the fix (`tests=3 failures=0`):

| case | HEAD | after |
|---|---|---|
| `docpurity#theEvidenceDocumentCarriesNoIssueReference` | fail — 6 `issue #N` sites | pass — 0 |
| `docpurity#theMovedProvenanceIsInTheWhyCompanion` | fail — none of the six numbers is in the companion | pass |
| `docpurity#theWhyCompanionMayCarryProvenance` | pass (counter-case: the companion already carries `issue #270`) | pass |

**Owning capability and guideline section.** `openspec/specs/documentation-ownership/spec.md`, "A guideline
document carries one kind of text" (its scenario "A rule sits in the normative layer and its rationale in the
companion", case `layers#aRuleIsNormativeAndItsRationaleIsACompanion`); the declared sensor row's recipes are
`guidelines/BacklogTooling.recipes.md` §9.

**Surface, counted before the plan** (HEAD):

```
$ tools/look.sh 'issue #' --path guidelines/BuildEvidence.md
LOOK: 6 matches in 1 files of .../guidelines/BuildEvidence.md for 'issue #'
```

surface: 6 sites in 1 normative document (6 edited lines), plus 3 companion sections in
`guidelines/BuildEvidence.why.md` receiving the moved provenance — the census above.

## What Changes

- `guidelines/BuildEvidence.md`: the six `issue #N` references are removed from the rule statements — lines 82
  (`#1279`), 143 (`#861`), 153 (`#921`), 154 (`#944`), 170 (`#1391`) and 257 (`#907`) — together with the two
  dated measurements bound to them at lines 82 and 153–154. Every rule's statement and refusal path is
  unchanged.
- `guidelines/BuildEvidence.why.md`: the six issue references and their two dates are recorded under the
  matching `## §4b`, `## §4d` and `## §4f` anchors, where the base document's own trailing pointer already
  sends the reader.
- `AGENTS.md`: the routing row "verdicts, evidence rules and coverage" states the lettered sections' size range,
  which the removal moves from 1.7–6.7 kB to 1.7–6.5 kB; the row is re-measured (`tools/check-doc-routes.sh`
  holds the figure).

## Impact

Documentation only — `guidelines/BuildEvidence.md`, `guidelines/BuildEvidence.why.md` and the routing row in
`AGENTS.md`. No compiled file is
touched, so no Gradle task exists for the delta and the structural checks stand in (`tools/check-doc-routes.sh`,
`tools/check-rule-routes.sh`, `tools/check-doc-values.sh`, `tools/check-openspec-hygiene.sh`). **Additive, not
breaking**: no rule statement, rule name or section number changes; the normative document only loses text its
companion keeps.
