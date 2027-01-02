# Proposal — a platform type yields the destination term

## Why

**Root cause.** The glossary row `destination#entity` (home `feature/navigation`) declares its type surface as
`Destination` (`tools/glossary/navigation.json:45`). The only whole type declaration of that spelling in the tree is
the variant `DeepLinkResult.Destination` nested in `com.naviveylin.core.platform`
(`core/src/main/java/com/naviveylin/core/platform/DeepLinkParser.kt:40`), and `guidelines/Glossary.md` §4 states that
only a coining kind (`concept`, `feature/<name>`) declares a term — `platform` does not — so `tools/check-glossary.sh`
refuses the row with `misplaced-term`:

```
check-glossary: misplaced-term destination#entity core/src/main/java/com/naviveylin/core/platform/DeepLinkParser.kt:40 — the declared term is declared in a 'platform' package (com.naviveylin.core.platform); only concept and feature/<name> coin a term
```

**Evidence, verified against the tree (issue #1620, detected by `tools/sensors/metrics/vocabulary-drift.sh`).** On the
base commit `7b302adc4f3bf376a2e573af7fa01bd0f4a41a63`:

- `bash tools/check-glossary.sh` exits `1` with the single hard refusal `misplaced-term destination#entity` (the two
  `drift` lines it prints are reported, not refused): `red 1 refusal(s) — drift,misplaced-term`.
- `evidence/destination-term-probe.sh` — the red case this change adds — is red on the base: `tests=1 failures=1`
  (`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`, timestamp `2026-12-26T01:49:35Z`).

- LOOP-ROUTE: guidelines/Glossary.md §4 — "The concept kind is the only global scope", the section whose rule
  "only a coining kind declares a term" (`guidelines/Glossary.md:62`) the defect contradicts.

**The requirement the defect contradicts.** `openspec/specs/domain-vocabulary/spec.md` "Only a coining kind declares
a term" (`:143`): "A row's home kind SHALL be `concept` or `feature/<name>`. A type declared in `port`,
`platform/<name>` or `shell` whose name is a declared term SHALL be reported". The tree violates it. The fix moves no
behaviour, so this change carries no `specs/` delta and changes no requirement.

## What Changes

- `core/src/main/java/com/naviveylin/core/platform/DeepLinkParser.kt` — the nested variant
  `DeepLinkResult.Destination` is renamed to `DeepLinkResult.Place` (declaration, KDoc link and every reference), so
  the `platform` package no longer declares a type whose whole spelling is the declared term `destination`.
- The call sites and tests that name the variant are realigned: `app/.../platform/share/SharedLocationParser.kt`,
  `auto/.../host/DeepLinkAction.kt`, `auto/.../navigation/NavigationSessionSeams.kt`, and the three
  `auto` deep-link test classes.
- `evidence/destination-term-probe.sh` — the red case, unchanged from the base run.

## Impact

- Files: `core/src/main/java/com/naviveylin/core/platform/DeepLinkParser.kt`;
  `app/src/main/java/com/naviveylin/platform/share/SharedLocationParser.kt`;
  `auto/src/main/java/com/naviveylin/auto/host/DeepLinkAction.kt`;
  `auto/src/main/java/com/naviveylin/auto/navigation/NavigationSessionSeams.kt`;
  `auto/src/test/java/com/naviveylin/auto/host/DeepLinkDecisionTest.kt`,
  `auto/src/test/java/com/naviveylin/auto/host/DeepLinkReadTest.kt`,
  `auto/src/test/java/com/naviveylin/auto/navigation/DeepLinkLogMessageTest.kt`.
- Modules: `:core`, `:app`, `:auto`.
- Additive or breaking: additive in behaviour — none changes. The rename is source-internal (an app-internal sealed
  interface variant), carries the same single constructor parameter and leaves the property `DeepLinkResult.destination`
  and the payload type `DeepLinkDestination` untouched. Rollback: restore the name `Destination` at the declaration
  and the seven call sites.
