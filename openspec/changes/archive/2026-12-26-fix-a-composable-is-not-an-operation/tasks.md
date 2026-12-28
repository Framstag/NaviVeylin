# Tasks — a `@Composable` function is a component, not an operation

Reference: `proposal.md` for the evidence and surface count, `design.md` for the carried annotation. No
Gradle build is owed — no compiled file changes (`guidelines/Build.md` §2, the scope block). The structural
checks that stand in are the gate's plan for this diff.

## 1. The red case, before the fix

- [x] 1.1 `tools/tests/check-glossary-selftest.sh` — add `glossary#aComposableIsNotAnOperation`: a fixture
      declaring `favorite#operation`, a `@Composable fun FavoritePickerDialog()` and a `fun favoriteLocations()`,
      asserting no `drift` line and a green run. *(spec: domain-vocabulary, "Surfaces are declared per
      grammatical role")*
      Verify: `bash tools/tests/check-glossary-selftest.sh --case glossary#aComposableIsNotAnOperation` fails
      on the base with `drift favorite#operation … observed=Favorite(1) in the operation role` —
      `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`tests=1 failures=1`).

## 2. The census rule

- [x] 2.1 `tools/glossary/census.awk` — carry a `@Composable` annotation to the `fun` it annotates, read the
      name as a `component` (`cmpname`) instead of an `operation`, and document the role in the header comment.
      *(spec: domain-vocabulary, "Surfaces are declared per grammatical role")*
      Verify: the new case passes and the whole self-test stays green — `evidence/green-after-fix.log`,
      `evidence/green-after-fix.xml` (`tests=26 failures=0`); `bash tools/check-glossary.sh --json` on the
      repository prints no `drift` row — `evidence/check-glossary-green.log`.
- [x] 2.2 Revert-check: removing the `cmpname` classification makes `glossary#aComposableIsNotAnOperation`
      fail again with the same red message; restore, then green — `evidence/revert-check.log`.

## 3. The guideline and the delta

- [x] 3.1 `guidelines/Glossary.md` §2 — the paragraph states that a `@Composable` function's name is read as
      a `component`, not an operation (issue #1619).
      Verify: `bash tools/look.sh 'operation. is a function'` finds the paragraph; the structural checks the
      gate's plan names pass — `evidence/structural-checks.log`.
- [x] 3.2 `openspec/changes/fix-a-composable-is-not-an-operation/specs/domain-vocabulary/spec.md` — the
      MODIFIED requirement names the scenario `glossary#aComposableIsNotAnOperation`.
      Verify: `openspec validate fix-a-composable-is-not-an-operation --strict` passes, and
      `bash tools/gen-feature-list.sh --check-classification` reports `unclassified: 0`.

## 4. Evidence

- [x] 4.1 `bash tools/loop/evidence-check.sh openspec/changes/fix-a-composable-is-not-an-operation --root .`
      passes — `evidence/evidence-check.log`.
