# Design — prune the native layer from the census find, and declare the main-source word

## Context

- Design D1 of the archived change `2026-11-11-domain-vocabulary-is-declared` (`design.md:24-37`) scopes the
  census to `app/src/main`, `auto/src/main` and `core/src/main`; its alternatives table rejects
  `:osmscout-client-java`, `app/src/main/cpp` and the test source sets.
- `tools/glossary/index.json:38-40` repeats that scope in the census comment, but the roots include
  `app/src/main`, whose subtree holds `cpp/`.
- `tools/check-glossary.sh:149-152` runs `find "$root/$r" -type f -name "*.$e"` per root and extension, so
  the native layer under `app/src/main/cpp` is scanned (142 Kotlin/Java files, including the JavaScout test
  sources). The census file count on the base is 545.
- `tools/glossary/mapsource.json:13-17` declares `installation#entity` with `surfaces.type = Installation`.
  No main-source Kotlin/Java file declares a type named `Installation`; the spelling is observed only as a
  camel-case word of native test method names. Excluding `cpp/` therefore turns the row into a real
  `phantom`.
- Main-source files carry the installation word in types such as `SlotInstall`, `StaleInstallCheck`,
  `RepositoryDatabaseInstaller` and `InstallFailed`; the census observes the word `Install` there. The other
  rows of the glossary declare the word component (`Repository`, `Update`, `Basemap`), not an exact
  whole-declaration name.

## Decisions

**Prune `cpp/` in the find, not in the roots.** The fix keeps the three declared roots and adds
`-path "$root/$r/cpp" -prune -o` before the `-type f -name` predicate in `tools/check-glossary.sh:149-152`.
This excludes the whole native subtree, including its embedded test sources, in one place; the roots remain
the three source sets design D1 names.

**Re-declare the row onto `Install`.** `tools/glossary/mapsource.json` changes `installation#entity`'s type
surface to `Install`, and `tools/gen-glossary.sh` regenerates `tools/glossary/GLOSSARY.md`. `Install` is the
main-source type word the project's own types spell (`SlotInstall`, `StaleInstallCheck`,
`RepositoryDatabaseInstaller`, `InstallFailed`) and the anchor rule is `SlotInstall`'s swap rule. It also
keeps `tools/gen-glossary.sh --check` green: a surface naming an exact declaration (`SlotInstall`) whose
hand-written KDoc is not the generated block would make the generator report `modified`.

**Alternatives eliminated.**

- Leave the census reading `app/src/main/cpp` and only re-declare the row: rejected — it keeps the census
  reading 142 files design D1 excludes, so the next native-only word is masked again (the recorded decision's
  option C).
- Remove the `installation#entity` row: rejected — the recorded decision B requires re-declaring it, and the
  word is a declared entity.
- Surface `SlotInstall`: rejected — `gen-glossary.sh --check` refuses because its hand-written KDoc is not
  the generated `declared by` block, and rewriting a hand-written KDoc violates the additive projection rule.
- Surface `MapUpdateItem` or `StoredMapUpdate`: rejected — both are whole declarations in non-coining packages
  (`core.mapsource.port` and `app.mapsource`), so `check-glossary.sh` would refuse them as
  `misplaced-term`.

## Goals / Non-Goals

Goals: the census reads exactly the three main source sets and never the native layer; the red case fails on
the base and passes after the prune; no glossary row is phantom.

Non-goals: adding or removing rows; changing any refusal word; touching the native layer; changing the
pre-existing `destination#entity` refusal (issue #1620).

## Risks

- A fixture with its own `app/src/main/cpp` is pruned for every root path; a root without `cpp` is unchanged
  because the prune path matches nothing.
- The census file count drops, so any quoted figure in a future change must use the new green run's count.

## Rollback

Revert the find hunk and the selftest case: the native layer returns to the census and the red case fails
again. Revert the row surface and regenerate `GLOSSARY.md`: the phantom returns. Revert the guideline
sentence and the spec delta.

## Open decisions

none
