# Proposal — fix-poi-unnamed-label-constant

## Why

Item #1204, class `improvement`, filed by the row `tools/sensors/metrics/sonar-maintainability.sh` for the
rule `kotlin:S1192` ("define a constant instead of duplicating this literal"). The item's body names
`MapCanvasScreenChromeBand.kt` and `MapManagerViewModel.kt` and three findings; those names are stale —
commit `00160cf6` ("the six sonar maintainability rules are cleared") already gave those files their
constants (`git log --oneline -3 -- app/src/main/java/com/naviveylin/platform/map/MapCanvasScreenChromeBand.kt
app/src/main/java/com/naviveylin/platform/mapmanager/MapManagerViewModel.kt` → `00160cf6` at the top).

What the rule still holds on this run's base, `7fd14f4b`, is one finding: the POI label fallback
`"(unnamed)"`, duplicated three times in one file.

**Root cause (one).** The fallback text a POI entry shows when it carries no name is spelled as a string
literal at each of the three places in `MapCanvasViewModelPoi.kt` that build a `LocationEntry`
(`app/src/main/java/com/naviveylin/platform/map/MapCanvasViewModelPoi.kt:186`, `:190`, `:215` on `7fd14f4b`;
`:197`, `:201`, `:226` once the declaration is added), so the literal is duplicated three times in one file
and `kotlin:S1192` files it at HIGH — nothing names the value, so nothing keeps the three copies equal.

**Red case — the number the delta must move.** A non-defect has no failing JUnit case, so the red case is
the row's own measurement, taken over a findings record derived from the tree
(`evidence/sonar-maintainability-probe.sh`: one `kotlin:S1192` issue per double-quoted literal a file
carries three or more times, fed to `tools/sensors/metrics/sonar-maintainability.sh` through the
`SENSORS_INPUT` record it accepts). Over a copy of the file as `7fd14f4b` carries it
(`evidence/red-probe-head.log`):

```
$ bash evidence/sonar-maintainability-probe.sh <copy of MapCanvasViewModelPoi.kt at 7fd14f4b>
# literal occurrences in the file:
#   3 "(unnamed)"
{"rule":"kotlin:S1192","severity":"HIGH","fingerprint":"57b4995730ae34f7571226b33f5fda7c185ac764125d9f38cd14a2c29079620b","measurement":"1","verdict":"violation","baseline":"","title":"kotlin:S1192: maintainability findings at or above the floor","claim":"kotlin:S1192 holds 1 open finding(s) at HIGH or above: app/src/main/java/com/naviveylin/platform/map/MapCanvasViewModelPoi.kt"}
# taken 2026-12-16T08:25:41Z at 7fd14f4b, 1 changed path(s) in the invoking tree
```

The reading after the fix (`evidence/green-probe.log`) is `"measurement":"0"`, `"verdict":"clear"`.

The previous round of this item had named the declaration `UNNAMED_POI_LABEL`, and the tree's own
hardcoded-string gate refused it: `UNNAMED_POI_LABEL =` matches `HardcodedStringScanner`'s display-field
pattern (`buildSrc/src/main/kotlin/com/naviveylin/build/i18n/HardcodedStringScanner.kt:67`, `:70`) because
the identifier ends in `label`, so `:app:checkHardcodedStrings` read the declaration as a rendered field
assigned a bare literal (the three sites it replaced were exempt: `entry.label.ifEmpty { … }` is not a
literal on the right-hand side). The owner's recorded decision of 2026-12-15T18:39:32Z settles that repair:
land it on this item's branch with a name that carries none of the eight display words, and correct the
record's route to the one the code takes.

**Owning requirement.** `openspec/specs/poi-search/spec.md:98` — "**THEN** the entry shows "(unnamed)" as
the primary text". The text stays; it gains one owner.

**Route.** `guidelines/UI.md` §10 "Internationalisation / Localisation", whose rule at
`guidelines/UI.md:302` is the one the previous round's constant name collided with: "**a field whose name
ends in a display word** — `text`, `title`, `label`, `description`, `hint`, `placeholder`, `message`,
`error` — whatever qualifier the name carries". The earlier record of this item routed to
`guidelines/Backlog.md` §3, which is the tracker's own guideline and states nothing about this file: the
route the code takes is the UI section that owns literal positions.

## What Changes

- `app/src/main/java/com/naviveylin/platform/map/MapCanvasViewModelPoi.kt` — declare one file-private
  constant, `UNNAMED_POI_FALLBACK = "(unnamed)"` (`:28` after the change), and make the three `ifEmpty`
  fallbacks (`:186`, `:190`, `:215` on the base; `:197`, `:201`, `:226` after it) read it.
- No other file changes. No requirement changes, no resource, no behaviour: every site still evaluates to
  the same text, and `ifEmpty` is still the fallback rule. The delta introduces no spec id, so the change
  carries `.openspec.yaml` with `skip_specs: true` and `tools/feature-list/specs.json` gains no row.

**Surface.** `./tools/look.sh '\(unnamed\)'` reports 30 matches in 20 files; the three this change edits are
the only ones that duplicate each other (the probe counts them as one literal repeated 3×, which is the
finding). Surface: 0 cases added, 0 rewritten, 0 fixtures realigned — one declaration and three call sites,
and no test names the constant this delta introduces.
