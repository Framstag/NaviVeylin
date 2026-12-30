# Proposal — the census excludes the native layer, and the installation row declares a main-source word

LOOP-ROUTE: guidelines/Glossary.md §1

## Why

**Root cause.** `tools/check-glossary.sh:149-152` enumerates every `.kt` and `.java` file below
`tools/glossary/index.json`'s census roots (`app/src/main`, `auto/src/main`, `core/src/main`, index line 39)
without pruning the native layer at `app/src/main/cpp`. Design D1 of the archived change
`2026-11-11-domain-vocabulary-is-declared` scopes the census to the three main source sets and rejects
`app/src/main/cpp` and the test source sets; the index's own census comment (line 38) states the same. The
native layer contributes 142 Kotlin/Java files, including `JavaScout/src/test`, and the only declared surface
observed solely there is `Installation` (as a camel-case word of native test method names). That masked
`installation#entity` as non-phantom. Once the native layer is excluded, `tools/glossary/mapsource.json:16`
declares a type surface no main-source file spells: no main-source type is named `Installation`.

**Evidence, verified against the tree (issue #1634).** On base
`2a309685e0125b7b6708fc2aaf651ac4ad2247ef` the red case
`glossary#theNativeLayerIsOutsideTheCensus` fails: the fixture places `class NativeInstallation` under
`app/src/main/cpp` and the census reads two files (`files=2`), so `installation#entity` is not refused as
`phantom` — XML `tests="1" failures="1"` (`2026-12-29T22:21:24Z`), recorded in `evidence/red-on-HEAD.log` and
`evidence/red-on-HEAD.xml`. With the scope fix, `bash tools/check-glossary.sh --json` reports the phantom for
`installation#entity`; after the row re-declaration it reports no `phantom`. The pre-existing base-red
`misplaced-term` for `destination#entity` (`DeepLinkParser.kt:40`) is issue #1620 and is unchanged by this
change.

**Owning capability and guideline.** `openspec/specs/domain-vocabulary/spec.md` gains the requirement "The
census reads the three main source sets"; `guidelines/Glossary.md` section 1 carries the census scope sentence
(`LOOP-ROUTE: guidelines/Glossary.md §1`).

**Surface counted before the plan.**

surface: 1 case added, 1 census find edited, 1 row re-declared, 1 guideline paragraph added —
`tools/look.sh 'census_roots'` (2 matches in 1 file) and `tools/look.sh 'installation#entity'` (5 matches in
4 files).

## What changes

- `tools/check-glossary.sh` prunes `$root/$r/cpp` in the census find, so the native layer is not scanned.
- `tools/tests/check-glossary-selftest.sh` adds `glossary#theNativeLayerIsOutsideTheCensus`: a surface observed
  only under `app/src/main/cpp` is refused as `phantom`.
- `tools/glossary/mapsource.json` re-declares `installation#entity` from `type=Installation` onto the
  main-source type word `Install`; `tools/glossary/GLOSSARY.md` is regenerated from the declaration.
- `guidelines/Glossary.md` section 1 states that the three roots are the whole census and that
  `app/src/main/cpp` and the test source sets are not read.

## Impact

- Files: `tools/check-glossary.sh`, `tools/tests/check-glossary-selftest.sh`, `tools/glossary/mapsource.json`,
  `tools/glossary/GLOSSARY.md`, `guidelines/Glossary.md`, and the new change artifacts under
  `openspec/changes/fix-the-census-excludes-the-native-layer/`.
- Specifications changed: `openspec/specs/domain-vocabulary/spec.md`, ADDED requirement "The census reads the
  three main source sets".
- Additive: the census file count drops by the 142 native files; no row is added or removed, no compiled file
  changes, no refusal word changes.
- Rollback: revert the find hunk, the row surface (and regenerate `GLOSSARY.md`), the guideline sentence and
  the selftest case; the phantom returns and the case is red again.
