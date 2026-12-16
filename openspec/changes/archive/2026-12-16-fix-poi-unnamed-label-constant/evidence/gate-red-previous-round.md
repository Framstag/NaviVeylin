# The gate's reading — red, and why

`LOOP-GATE: tests=13 failures=0 errors=2 … — failing: ./gradlew test -PforceTests -PjvmTestsOnly
--no-build-cache ./gradlew :app:assembleMobileDebug --no-build-cache`

Both failing steps fail on the same task, `:app:checkHardcodedStrings` (registered in
`app/build.gradle.kts:391`, run by `preBuild`), and the gate's own base-red measurement says the tree is
not carrying a base defect: `LOOP-GATE-BASERED-MEASURE … recorded — 0 case(s) red at 7de91a1980ad`. The
finding is this change's:

```
app/src/main/java/com/naviveylin/platform/map/MapCanvasViewModelPoi.kt:20: hardcoded display text — "(unnamed)"
```

## The mechanism

`HardcodedStringScanner` matches a rendered field's assignment by the *name* it ends in —
`DISPLAY_FIELD = (?i)(text|title|label|description|hint|placeholder|message|error)\s*=`
(`buildSrc/src/main/kotlin/com/naviveylin/build/i18n/HardcodedStringScanner.kt`, `DISPLAY_NAME` /
`DISPLAY_FIELD`). The declaration this change adds is

```kotlin
private const val UNNAMED_POI_LABEL = "(unnamed)"
```

and `UNNAMED_POI_LABEL =` matches `label =` case-insensitively, so the guard reads the declaration as a
`label` field assigned a bare display literal. The three sites it replaces were exempt: their right-hand
side is `entry.label.ifEmpty { … }`, not a literal, so the line carries no `DISPLAY_FIELD` match — which is
why the same text passed the guard three times before this change and fails once.

So the guard is not objecting to the string the capability requires (`openspec/specs/poi-search/spec.md:98`
still requires it) and not to naming it: it objects to the identifier's own suffix.

## What would clear it, and why the repair is not in this tree

One token: name the declaration without a display-word suffix — `UNNAMED_FALLBACK`, `UNNAMED_TEXT`
(`text` is a display word, so that one still matches), `PLACEHOLDER_NAME` (`placeholder` matches) — the
safest being a name carrying none of the eight words, e.g. `UNNAMED_POI_FALLBACK`. Nothing else in the hunk
moves: the same three sites read it, the same string is the value.

That repair was not applied after the gate returned, on the loop's own rule (issue #837): the gate names the
tree it measured and a round's diff names the tree it was written from, so a change made after the gate leaves
a tree no gate measured. The change is archived as measured and the item is reported with this output; the
next round starts from the rename above.

## This change's other readings, for contrast

- `evidence/red-probe-head.log` — the row on HEAD: `"measurement":"1"`, `"verdict":"violation"`.
- `evidence/green-probe.log` — the row after the fix: `"measurement":"0"`, `"verdict":"clear"`.
- `evidence/revert-check.log` — the mutation reads `1`, the restore reads `0`, the file is byte-identical.
- `bash tools/loop/evidence-check.sh openspec/changes/archive/2026-12-15-fix-poi-unnamed-label-constant
  --root .` — `evidence-check: PASS` (C1–C6, 163 file:line pointers resolved, 1 route resolved).

The row this item exists for reads 0; the tree's i18n gate reads 1. The item is blocked on the second.
