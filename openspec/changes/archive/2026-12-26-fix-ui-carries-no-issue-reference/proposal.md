# `guidelines/UI.md` carries no tracker provenance

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `52f7c07a38f5d6995eb9cf803f3c3f0702d67097` (2026-12-26). The
`doc-context` row's `normative-purity` scope reports, one condition per `(document, token)`:

```
$ SENSORS_ROW='{"scope":"normative-purity"}' SENSORS_THRESHOLD=1 SENSORS_ROOT=. \
    bash tools/sensors/metrics/doc-context.sh 2>/dev/null | awk '/"document":"UI"/'
{"document":"UI","token":"issue","fingerprint":"a2a2eee858a6aa718724b1761b85c4f9e8bb75da0047a45505c2951f32145a5d","measurement":"233","verdict":"violation","baseline":"","title":"the normative document carries rationale or procedure","claim":"guidelines/UI.md line 233 carries a issue the normative layer must not hold — move it into guidelines/UI.why.md or guidelines/UI.recipes.md"}
```

The item's recorded measurement is line 233, and the census prints one line per occurrence:

```
$ tools/look.sh 'issue #' --path guidelines/UI.md
LOOK: 1 matches in 1 files of .../guidelines/UI.md for 'issue #'
LOOK-FILE: guidelines/UI.md 1
guidelines/UI.md:233:  (change `the-start-window-carries-the-presentation`, spec `dark-mode`, issue #1328.)
```

**Root cause, one sentence.** `guidelines/UI.md` states the §9 start-window rule beside the tracker issue that
motivated it — `issue #1328` at `guidelines/UI.md:233` — so the normative layer carries provenance the
requirement `documentation-ownership` "A normative document carries no rationale and no procedure" sends to the
`.why.md` companion.

**The red test** (`evidence/red-probe.sh`, `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`). Three cases
over the two files; two red on HEAD (`tests=3 failures=2`), green after the fix (`tests=3 failures=0`):

| case | HEAD | after |
|---|---|---|
| `docpurity#theUiDocumentCarriesNoIssueReference` | fail — 1 `issue #N` site | pass — 0 |
| `docpurity#theMovedProvenanceIsInTheWhyCompanion` | fail — the number is not in the companion | pass |
| `docpurity#theWhyCompanionMayCarryProvenance` | pass (counter-case: the companion already carries `issue #880`) | pass |

**Owning capability and guideline section.** `openspec/specs/documentation-ownership/spec.md`, "A guideline
document carries one kind of text" (its scenario "A rule sits in the normative layer and its rationale in the
companion", case `layers#aRuleIsNormativeAndItsRationaleIsACompanion`); the condition itself is the declared
`normative-purity` row under "A normative document carries no rationale and no procedure", and the row's
recipes are `guidelines/BacklogTooling.recipes.md` §9.

**Surface, counted before the plan** (HEAD):

```
$ tools/look.sh 'issue #' --path guidelines/UI.md
LOOK: 1 matches in 1 files of .../guidelines/UI.md for 'issue #'
```

surface: 1 site in 1 normative document (1 edited line), plus 1 companion section in `guidelines/UI.why.md`
receiving the moved provenance — the census above.

## What Changes

- `guidelines/UI.md`: the `issue #1328` reference is removed from the §9 rule's provenance parenthetical at
  `guidelines/UI.md:233`, which keeps the change and spec names it already carried. Every rule statement, rule
  name and section number stays as it was.
- `guidelines/UI.why.md`: the issue number is recorded under the `## §9` anchor, where the companion already
  carries the dark-chrome rationale.

**Not changing**: no requirement text, no rule, no section number, no compiled file, and no recipe.

## Impact

Documentation only: `guidelines/UI.md`, `guidelines/UI.why.md`, and this change's own directory. No compiled
file is touched, so no Gradle task exists for the delta and the structural checks stand in. Rollback:
`git revert` of the one commit restores the reference.
