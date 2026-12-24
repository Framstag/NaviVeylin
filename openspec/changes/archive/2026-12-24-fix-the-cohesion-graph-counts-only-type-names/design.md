# Design — fix-the-cohesion-graph-counts-only-type-names

## Root cause

At the base, `tools/sensors/metrics/package-cohesion.sh:86` (now the guarded loop at `:91`) recorded a
declaration line's declared name as the first identifier-like word after the first word, so a modifier before the
declaration keyword is skipped but the keyword itself (`class`, `enum`, `object`) is accepted as a name.
`declared["class"]` therefore names the last file with a modified class declaration (`TileCache.kt` in
`com.naviveylin.platform.map`), and the END pass joins every file carrying the word `class` to it.
`declared["class"]` and `declared["enum"]` add 51 + 6 spurious edges in that row and lift its largest component
from 36 to 38 of 44 files.

## The single fix

In the graph awk, record only a word that is neither a modifier nor a declaration keyword: add a keyword map in
`BEGIN` (`:77`) and skip those words in the declaration loop (`:91`). `class Foo` still records `Foo`; `data class
Foo`, `internal enum class Foo` and `internal object Foo` also record `Foo`, and the keyword itself is never a
node label. No other rule changes.

`guidelines/BacklogTooling.recipes.md` §9 already states the rule this script was failing ("file A depends on
file B when A's text carries B's declared top-level type name"); the change makes the script obey that text, so
no guideline wording edit is owed. The routed section is `guidelines/BacklogTooling.md` §9.

## Blast radius and rollback

Touches `tools/sensors/metrics/package-cohesion.sh` (one awk block), one case in
`tools/sensors/tests/sensor-cases.sh`, one mutation in `tools/sensors/tests/sensor-mutations.sh`, and the
change's own OpenSpec artifacts. Rollback reverts those hunks; the measurement returns to 0.864 for
`com.naviveylin.platform.map` and the false violation returns. The same keyword hub had inflated
`app.data` to 1.000 (30 of 30); the corrected graph measures 19 of 30 (0.633, clear), the value item #1636's
condition had hidden behind the same defect.

## Alternatives eliminated

- **Split `com.naviveylin.platform.map`.** Eliminated: the row's real declared-name graph is 36 of 44 (0.818),
  below the 0.85 bound, so this row does not ask for a split; and `platform.map` is reachable by
  `./tools/look.sh 'platform.map'` in 615 matches over 283 files, far beyond the 30 sites a 300-turn worker can
  own. The package's 44-file extent is a separate `package-extent` condition with its own baseline grant.
- **Raise the `package-blob` threshold.** Eliminated: the bound is not the defect; the true share is already
  below it once the parser reads declared names.

LOOP-ROUTE: guidelines/BacklogTooling.md §9
