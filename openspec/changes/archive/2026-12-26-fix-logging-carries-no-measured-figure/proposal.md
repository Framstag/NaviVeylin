# `guidelines/Logging.md` carries no measured figure

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `cc26c5f973a768ca1dae68dc67a367be335796cf` (2026-12-26). The
`doc-context` row's `normative-purity` scope reports one condition per `(document, token)`; on the base content
`guidelines/Logging.md` carries one:

```
$ tools/look.sh '\(measured [0-9]' --path guidelines/Logging.md        # base content
LOOK: 1 match in 1 files of .../guidelines/Logging.md for '\(measured [0-9]'
guidelines/Logging.md:52:  shipped stylesheet reports many names per file (measured 2026-11-13 on `emulator-5554` with a stale
```

The row's own reading is the tracker footer the item was filed with — fingerprint
`5975dd7288948ed1a035b468688070d36a51db2fab884d3f5f3c7cf7e32cb3ad`, token `measured`, line 52:

```
<!-- sensor: normative-purity fingerprint=5975dd7288948ed1a035b468688070d36a51db2fab884d3f5f3c7cf7e32cb3ad verdict=violation measurement=52 baseline= -->
<!-- condition: {"document":"Logging","token":"measured"} -->
```

**Root cause, one sentence.** The rule statement `guidelines/Logging.md` §2 "a stylesheet load reports unknown
types once per parsed style file" carries the dated measurement that motivated its shape — a `(measured
2026-11-13 …)` figure at `guidelines/Logging.md:52` and a dated load tally at `:58` — so the normative layer
holds text the requirement `documentation-ownership` "A normative document carries no rationale and no procedure"
reserves for the companion, which already states the figure.

**The red test** (`evidence/red-probe.sh`, `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`). Three cases
over `guidelines/Logging.md` and its companion; one red on HEAD (`tests=3 failures=1`), green after the fix
(`tests=3 failures=0`):

| case | HEAD | after |
|---|---|---|
| `docpurity#theLoggingDocumentCarriesNoMeasuredFigure` | fail — 1 `(measured YYYY-` figure | pass — 0 |
| `docpurity#theMovedFigureIsInTheCompanion` | pass — the companion already states the figure | pass |
| `docpurity#theStylesheetRuleStays` | pass (counter-case: the rule statement is present) | pass |

**Owning capability and guideline section.** `openspec/specs/documentation-ownership/spec.md`, "A normative
document carries no rationale and no procedure" (its scenario "A measurement inside a rule is a condition", case
`layers#aFigureInANormativeDocumentIsACondition`); the condition itself is the declared `normative-purity` row,
and the row's recipes are `guidelines/BacklogTooling.recipes.md` §9. The edited section is
`guidelines/Logging.md` §2 "Native log integration (NaviVeylin side)".

**Surface, counted before the plan** (HEAD):

```
$ tools/look.sh '\(measured [0-9]' --path guidelines/Logging.md
LOOK: 1 match in 1 files of .../guidelines/Logging.md for '\(measured [0-9]'
```

surface: 1 flagged site in 1 normative document, plus the dated load tally on the same rule's line 58 — 2 edited
lines in `guidelines/Logging.md`, no companion edit (the measurement is already in
`guidelines/Logging.recipes.md` §2) — the census above.

## What Changes

- `guidelines/Logging.md` §2: the rule statement "a stylesheet load reports unknown types once per parsed style
  file" keeps every clause; the `(measured 2026-11-13 on `emulator-5554` … `amenity.oss` 103 of them)` figure at
  `guidelines/Logging.md:52` and the dated load tally `(5 loads measured 2026-11-13; 13 in the 2026-10-02
  measurement = 104 lines, `TODO.md` §120)` at `:58` are removed.
- The count rule that survives — what a load reports is a property of the **installed data**, a predating
  database reports many names per file while a downloaded one reports at most two by-design names, the remedy is
  a re-download, and a startup loads the set more than once so compare per file — is stated without the
  measurement, which `guidelines/Logging.recipes.md` §2 already carries.

## Impact

Documentation only — `guidelines/Logging.md`. No compiled file is touched, so no Gradle task exists for the delta
and the structural checks stand in (`tools/check-doc-routes.sh`, `tools/check-openspec-hygiene.sh`).
**Additive, not breaking**: no rule statement, rule name or section number changes; the normative document only
loses the measurement its companion keeps.
