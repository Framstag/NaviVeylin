# Proposal — a `@Composable` function is the component it builds, not an operation

LOOP-ROUTE: guidelines/Glossary.md §2

## Why

**Root cause.** `tools/glossary/census.awk:102` reads the name a `fun` declaration introduces as the
`operation` role whatever its case, and the camel-case split writes the head word of that name as an
`operation` occurrence (`census.awk:103-104`). A Kotlin `@Composable` is PascalCase by convention —
`ZoomControls` (`app/src/main/java/com/naviveylin/mapoverlay/ZoomControls.kt:26`), `FavoritePickerDialog`
(`app/src/main/java/com/naviveylin/ui/route/FavoritePickerDialog.kt:37`), `FavoriteItem`,
`FavoriteSearchResults` and `FavoriteGroupDropdown` — so the census observes `Zoom` and `Favorite` in the
operation role beside the declared lowerCamelCase surfaces `zoom` and `favorite`, and
`tools/check-glossary.sh:520-529` reports the split as `drift`.

**Evidence, verified against the tree (issue #1619).** On base `7b302adc4f3bf376a2e573af7fa01bd0f4a41a63`,
`bash tools/check-glossary.sh --json` prints the two `drift` rows the `vocabulary-drift` sensor files:

```
{"refusal":"drift","key":"favourites/favorite#operation",…,"detail":"declared=favorite(193) observed=Favorite(5) in the operation role; reported, not refused","hard":false}
{"refusal":"drift","key":"zoom#operation",…,"detail":"declared=zoom(429) observed=Zoom(1) in the operation role; reported, not refused","hard":false}
```

The red case `glossary#aComposableIsNotAnOperation` (`tools/tests/check-glossary-selftest.sh:330`) fails on
the base with `drift favorite#operation … observed=Favorite(1) in the operation role` — XML
`tests="1" failures="1"` (`2026-12-26T00:00:00Z`), `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`.

**Owning capability and guideline.** `openspec/specs/domain-vocabulary/spec.md` requirement "Surfaces are
declared per grammatical role" (`:95`) owns the role a surface is read in; `guidelines/Glossary.md` §2
(`:27`) carries the paragraph and is the only place the rule "an `operation` is a function" is written.

**Surface counted before the plan.**

surface: 1 case added, 1 census rule edited, 1 guideline sentence updated, 1 requirement modified —
`tools/look.sh 'operation. is a function'` (1 file) and `tools/look.sh 'role = "operation"'` (1 file).

## What changes

`tools/glossary/census.awk` carries a `@Composable` annotation to the `fun` declaration it annotates and
reads that declaration's name — and its camel-case head word — as a `component`, so no `Favorite`/`Zoom`
operation-role occurrence survives. `guidelines/Glossary.md` §2 states the exception.

## Impact

- Files: `tools/glossary/census.awk` (the rule), `tools/tests/check-glossary-selftest.sh` (the case),
  `guidelines/Glossary.md` §2 (the paragraph).
- Specifications changed: `openspec/specs/domain-vocabulary/spec.md`, requirement "Surfaces are declared per
  grammatical role" (ADDED scenario `glossary#aComposableIsNotAnOperation`).
- Additive: no row, declared surface or other refusal changes. The two `drift` rows the item names disappear
  and every other glossary finding and count is unchanged.
- Rollback: revert the census hunk; the two `drift` rows return and the case is red again.
