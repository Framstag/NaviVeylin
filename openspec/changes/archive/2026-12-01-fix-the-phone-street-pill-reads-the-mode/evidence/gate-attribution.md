# Gate attribution — #37 (phase F)

The gate line this item was handed (run once):

    LOOP-GATE: tests=51 failures=139 errors=1 (./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache 78s, tools/check-compose-sandbox-rule.sh 1s, tools/tests/check-compose-sandbox-rule-selftest.sh 0s, bash tools/gen-feature-list.sh --check-classification 4s, tools/check-doc-values.sh 0s, tools/tests/check-doc-values-selftest.sh 0s, tools/check-doc-routes.sh 1s, tools/tests/check-doc-routes-selftest.sh 9s, tools/mutate.sh --mutations tools/tests/check-doc-routes-mutations.json --list 0s, tools/check-todo-references.sh 1s, tools/check-openspec-hygiene.sh 0s, tools/tests/check-openspec-hygiene-selftest.sh 0s)

It did not pass. Both red steps are attributed below to work this change does not
touch. The copied results this file cites are `base-red-excerpt.txt` and
`gate-gradle-failures.txt` in this directory (both also in the item directory
`/home/tim/projects/NaviVeylin/.pi/issue-loop/items/37`), plus the two focused XMLs
already here.

## The change's own paths (from `measure.log`, this directory)

    LOOP-MEASURE base=6d0ef290aa192a36b75c09e73278ea8625ee7a32 paths=4 insertions=50 deletions=15
    LOOP-MEASURE-PATH app/src/main/java/com/naviveylin/ui/map/MapCanvasScreenChromeBand.kt
    LOOP-MEASURE-PATH app/src/main/java/com/naviveylin/ui/map/MapCanvasScreen.kt
    LOOP-MEASURE-PATH app/src/main/java/com/naviveylin/ui/map/StreetNamePill.kt
    LOOP-MEASURE-PATH app/src/test/java/com/naviveylin/ui/map/FreeDrivingStreetPillComposeTest.kt

The change's own class is **green at the gate**: `gate.log` carries zero
`FAILED` lines for `FreeDrivingStreetPillComposeTest`, and the focused XMLs here
read `tests="7" failures="0"` (2026-12-01T07:46:47Z) green and
`tests="7" failures="1"` (2026-12-01T07:46:20Z) with the guard mutated — the
pair `LOOP-RED-TEST` names, confirmed by the gate child's evidence-check
(`C2 test tallies: 4 pairs confirmed … evidence-check: PASS`).

## 1. The gradle step's `failures=` were red on the base before this work

Measured on the pre-change base of this item's tree, same command
(`base-red.log`, excerpt copied here):

    # 2026-12-01T07:52:45Z — ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache on 6d0ef290aa19, gate exit 1
    LOOP-GATE-BASE: 6d0ef290aa192a36b75c09e73278ea8625ee7a32 (from --base)
    LOOP-BASERED: tests=0 failures=1484 errors=0 (./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache 92s) — failing: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache

and the base run printed the very tally the gate run printed:
`681 tests completed, 77 failed` (`base-red.log:203675`;
`gate.log:9842` and `gate.log:10643`).

Case sets: the base run recorded 1487 distinct failing cases; the gate run's
failing cases number 248 lines (doubled output) over 32 classes, 23 of which are
also red at base. The 52 gate-failing cases not recorded at base sit in exactly
nine classes —
`AddressBookSheetComposeTest, AreaFitViewModelTest, AutoMapRendererFollowAnchorTest,
CompassNeedleStrokeTest, FreeDrivingBackgroundLeaseTest, KeepScreenOnEffectTest,
LicensesViewModelTest, NavigationNotificationBuilderTest, OsmAttributionComposeTest`
(list in `gate-gradle-failures.txt`). None of the nine executes any of the four
measured paths: none hosts `FreeDrivingStreetPill`, `streetPillAtTop` or the
chrome band — e.g. `KeepScreenOnEffectTest` sets its content to
`KeepScreenOnEffect(...)` directly, the composable defined in
`app/src/main/java/com/naviveylin/ui/map/MapCanvasScreenParts.kt:471`, a file this
change does not edit; `NavigationNotificationBuilderTest` (the largest gate-only
count) is the car notification builder; `FreeDrivingBackgroundLeaseTest` is the
location lease. The failures are cases outside the paths this change edits.

## 2. The hygiene step's errors name only four other changes' deltas

The gate's own output (copied in `gate-gradle-failures.txt` / the item's
`worker-tail-report-gate-output.txt`):

    ::error file=openspec/changes/fix-the-bounds-are-one-answer/.openspec.yaml::no 'x-issue:' field …
    ::error file=openspec/changes/fix-the-bounds-are-typed/.openspec.yaml::no 'x-issue:' field …
    ::error file=openspec/changes/fix-the-branch-question-reads-the-shape/.openspec.yaml::no 'x-issue:' field …
    ::error file=openspec/changes/fix-the-remaining-case-groups-live-in-their-own-files/.openspec.yaml::no 'x-issue:' field …

Four open changes this change never writes. The hygiene step was green on the
same base, and its open-change listing carried none of the four — they arrived
from other items after the base was taken (`base-red.log`, excerpt copied here):

    LOOP-GATE-BASE: 6d0ef290aa192a36b75c09e73278ea8625ee7a32 (from --base)
    gate: tools/check-openspec-hygiene.sh
    Every open change names its issue: openspec/changes/al-prefixed-loop-skills=none, openspec/changes/a-role-bound-ends-its-own-round=#1015, openspec/changes/a-rotated-stream-keeps-every-turn=#971, openspec/changes/dedupe-stylesheet-loads=none, openspec/changes/every-check-row-convicts-a-path=#1014, openspec/changes/fix-a-case-wait-decided-by-its-record=none, openspec/changes/fix-car-follow-reengage-render=none, openspec/changes/fix-car-menu-row-capacity=#1112, openspec/changes/fix-compound-name-matching=none, openspec/changes/fix-details-screen-observation-scope=none, openspec/changes/fix-map-data-version-mismatch=none, openspec/changes/fix-navigation-engine-fault-isolation=none, openspec/changes/fix-open-database-path-validation=none, openspec/changes/fix-phone-pan-display-window=none, openspec/changes/fix-poi-symbol-icons=none, openspec/changes/fix-start-map-selection=none, openspec/changes/fix-the-result-bound-is-the-tail=#1004, openspec/changes/idea-shape=none, openspec/changes/pin-the-decision-answer-shape=none, openspec/changes/shape-idea=none, openspec/changes/sonar-findings-as-sensor-signals=none, openspec/changes/store-assets-from-the-emulators=none, openspec/changes/the-bounds-are-typed=#1119, openspec/changes/the-budget-is-typed=#1120, openspec/changes/the-child-window-is-its-own-reading=#1013, openspec/changes/the-device-evidence-nobody-could-collect=#1017, openspec/changes/the-free-text-index-matches-words=#1016, openspec/changes/the-item-table-names-the-session-model=#972, openspec/changes/the-run-state-is-typed=#1038, openspec/changes/the-spend-is-folded-once=#1121.
    gate: tools/check-openspec-hygiene.sh — 1s
    LOOP-BASERED: tests=0 failures=0 errors=0 (tools/check-openspec-hygiene.sh 1s) — failing:none

This change's own diff is the four `app/src/` paths above — no other change's
`.openspec.yaml`, and the change itself is archived, so it is not in the open
set the hygiene step reads.

## Verdict

Both failing steps are red on work this change does not touch: the gradle
tally was already red on base `6d0ef290aa19` and stays red, every failing case
lies outside the four measured paths, and the hygiene errors are four other
changes' open deltas. The change's own class is green, its red-test pair is in
this directory, and the change was archived before the gate (tasks.md 4.4).
