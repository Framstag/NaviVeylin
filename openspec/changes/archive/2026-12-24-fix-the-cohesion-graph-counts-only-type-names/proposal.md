# Proposal — fix-the-cohesion-graph-counts-only-type-names

## Why

Item #1637, class `improvement`, filed by the `package-blob` sensor row:
`app: com.naviveylin.platform.map is 0.864 one component (38 of 44)`.

**Root cause (one).** At the base, `tools/sensors/metrics/package-cohesion.sh:86` (now the guarded loop at
`:91`) took the first identifier after the first word of a declaration line as the declared top-level type name. On a modified declaration (`data class Foo`,
`sealed class Foo`, `internal enum class Foo`, `internal object Foo`) that identifier is the keyword `class`,
`enum` or `object`, not the type name: `declared["class"]` ends up the last modified-class file in the row
(`TileCache.kt` for `com.naviveylin.platform.map`), and every file whose text carries that keyword gets a false
edge to it. That turns the package's real 36-of-44 component (0.818, below the 0.85 bound) into the reported
38-of-44 (0.864).

**Red case — the case the delta owns.** `packageCohesion#aDeclarationKeywordIsNotATypeName` is red on HEAD:
four unrelated files (`data class`, `sealed class`, `internal enum class`, `internal object`) measure
`1.000	4	4` where the declared-name graph has no edge (`evidence/red-on-HEAD.xml`:
`tests="1" failures="1" errors="0"`, 2026-12-24T04:20:22Z).

**Surface.** surface: 1 case added, 0 rewritten, 0 fixtures realigned — `./tools/look.sh 'package-cohesion'
--path tools` (engine `tools/sensors/metrics/package-cohesion.sh`, cases `tools/sensors/tests/sensor-cases.sh`,
mutations `tools/sensors/tests/sensor-mutations.sh`, registry `tools/sensors/sensors.json`).

## What Changes

`tools/sensors/metrics/package-cohesion.sh`'s graph awk records only declared top-level type names, skipping
declaration modifiers and keywords. One sensor case (`packageCohesion#aDeclarationKeywordIsNotATypeName`), one
mutation (`1.6`) and one `backlog-sensors` requirement carry the rule.

LOOP-ROUTE: guidelines/BacklogTooling.md §9
