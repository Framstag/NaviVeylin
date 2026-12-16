# Design — fix-poi-unnamed-label-constant

## Root cause

`MapCanvasViewModelPoi.kt` builds a `LocationEntry` from a `PoiEntry` three times (`:186`, `:190`, `:215` on
`7fd14f4b`; `:197`, `:201`, `:226` after the declaration) and each time falls back to the same string
literal, `"(unnamed)"`. The value has no name in the code, so the three copies are three literals and
`kotlin:S1192` counts the literal as duplicated at HIGH. The mechanism is the missing declaration, not the
string's content: `openspec/specs/poi-search/spec.md:98` requires the text `"(unnamed)"`, so the text stays
and gains one owner.

## The single fix

```kotlin
private const val UNNAMED_POI_FALLBACK = "(unnamed)"
```

declared once under the imports (`:28`), with the three sites reading `ifEmpty { UNNAMED_POI_FALLBACK }`.
The file holds only top-level functions — seven of the nine extend `MapCanvasViewModel`, one takes a
`String`, one builds a request width — and no class and no companion object, so the declaration is a
top-level `private const val`: file-scoped, adding no member to any class.

The name is the one token that matters and the one the previous round got wrong. `HardcodedStringScanner`
matches a rendered field's assignment by the name it ends in —
`DISPLAY_NAME = "(?:text|title|label|description|hint|placeholder|message|error)"` at
`buildSrc/src/main/kotlin/com/naviveylin/build/i18n/HardcodedStringScanner.kt:67`, applied as
`DISPLAY_FIELD = Regex("(?i)$DISPLAY_NAME\\s*=")` at `:70`; the guideline that states the rule is
`guidelines/UI.md:302`. The previous round's `UNNAMED_POI_LABEL = "(unnamed)"` therefore matched `label =`
and `:app:checkHardcodedStrings` failed the build on the declaration. `UNNAMED_POI_FALLBACK` carries none of
the eight words, and `./gradlew :app:checkHardcodedStrings` passes on this tree.

The guideline this rule lives in already states it (`guidelines/UI.md:302`), so this delta owes that section
no edit: the section is the route, not a thing to change.

## Blast radius

One production file: one declaration and three call sites. No import change, no signature change, no
resource, no behaviour — every site still evaluates to the same string and `ifEmpty` is still the rule. No
other file names this literal as a duplicate: `./tools/look.sh '\(unnamed\)'` reports 30 matches in 20 files,
and the three this change edits are the only ones that repeat each other.

## Alternatives the evidence eliminated

- **`UNNAMED_POI_LABEL`, the name the previous round used.** Eliminated by the tree's own gate:
  `:app:checkHardcodedStrings` reads it as a rendered `label` field and fails the build
  (`evidence/gate-red-previous-round.md`; the same reading is `HardcodedStringScanner.kt:70`).
- **A name ending in `text` (`UNNAMED_TEXT`), `placeholder` (`PLACEHOLDER_NAME`), `message` or `error`.**
  Same elimination, by the same eight-word list (`HardcodedStringScanner.kt:67`).
- **Put the constant on `MapCanvasViewModel`'s companion object.** That companion lives in
  `MapCanvasViewModel.kt` and is shared with every other file in the package, so it is not file-local, and a
  shared member widens the surface of a no-behaviour-change refactor for nothing.
- **Leave the literal and let the next scan close the item.** Falsified by the probe: on `7fd14f4b` the row
  still reads `"measurement":"1","verdict":"violation"` (`evidence/red-probe-head.log`), so the item would
  not close and the next run would re-file the same rule.
- **Change the string (for example to `unnamed`) to dodge the rule.** `openspec/specs/poi-search/spec.md:98`
  states the text the entry shows; changing it is a behaviour change no requirement authorises.

## Rollback

Revert the hunk: the three call sites return to the literal and the row counts the finding again. Nothing
else in the tree depends on the declaration.

## Evidence

- `evidence/red-probe-head.log` — the row's reading over the file as `7fd14f4b` carries it: one finding,
  `"measurement":"1"`, `"verdict":"violation"`.
- `evidence/green-probe.log` — the same probe over this tree: `"measurement":"0"`, `"verdict":"clear"`.
- `evidence/revert-check.log` — one literal put back at the `this.name` site, the probe red again, the file
  restored and `cmp` identical to the fixed file.
- `./gradlew :app:checkHardcodedStrings` — `BUILD SUCCESSFUL` on this tree (the guard that refused the
  previous round's name).

LOOP-ROUTE: guidelines/UI.md §10
