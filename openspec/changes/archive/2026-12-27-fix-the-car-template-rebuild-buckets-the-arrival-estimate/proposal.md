# Proposal — the car template rebuild buckets the arrival estimate

- LOOP-ROUTE: guidelines/BuildNative.md §10f

## Why

**Root cause.** `NavigationTemplateMapper.hasStateChanged`
(`auto/src/main/java/com/naviveylin/auto/navigation/NavigationTemplateMapper.kt:386`) compares the
arrival estimate at 1 s granularity — `old.etaMillis / 1000 != newState.etaMillis / 1000` — while every
distance term above it (`:377-378`, `:384-385`) compares the value as the host displays it
(`displayedDistanceBucket`). The native engine re-derives the estimate from every position update
(`app/src/main/cpp/libosmscout/libosmscout/src/osmscout/navigation/ArrivalEstimateAgent.cpp:34` handles
each `PositionAgent::PositionMessage`; `:78` pushes an `ArrivalEstimateMessage` per fix), so at the ~1 Hz
GPS rate the comparison is true on every fix and the navigation template is rebuilt per position update.
The item was filed by the archived change `fix-host-crash-residual-paths` tasks 4.2/4.4 (issue #40,
nvid 64).

The gate's KDoc excluded the estimate on purpose (`:363-372`, "the arrival estimate keeps its own
comparison: a shifted estimate is displayed content"), but the host's ETA card renders the arrival as a
clock time at the displayed minute, so a sub-minute shift is not displayed content.

**Evidence, verified against the tree (issue #40).** The red case
`NavigationTemplateMapperTest#hasStateChanged_ignoresASubMinuteArrivalEstimateChange` fails on the base:
two states that differ only in `etaMillis` inside one displayed minute (`1_700_000_000_000` vs
`1_700_000_030_000`) make the gate answer `true`, a rebuild for a number the card cannot show — XML
`tests="1" failures="1"` (`2026-12-27T01:22:16.471Z`), `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`. After
the change the case passes and
`hasStateChanged_detectsAnArrivalEstimateChangeAcrossTheDisplayedMinute` covers the other side — XML
(`2026-12-27T01:22:33.529Z`), `evidence/after-change.log` and `evidence/after-change.xml`.

The device behind the displayed granularity: on the car AVD (`emulator-5556`, `sdk_gcar_dd_x86_64`,
Android 13) the app's own ETA text is a minute and a clock time — `Diag/HOST: NOTIF post … text='in -- ·
arrive 02:15 · 9 min · 8,4 km'` — while the engine re-emits the estimate every second
(`Diag/HOST: trip update remaining=8403m eta=1798334114783`, then `…15783` one second later, then
`…16783`) — `evidence/car-nav.logcat.txt`; the navigation template's card shows the current street and the
remaining distance — `evidence/car-nav-card.png`. The recipe that drove it is
`guidelines/BuildNative.recipes.md` §10a.

**Owning capability and guideline.** `openspec/specs/car-host-fault-isolation/spec.md` owns "Bounded
host-facing traffic while not visible" (its template-rebuild list omits the arrival estimate);
`guidelines/BuildNative.md` §10f "Two checks that need evidence before a behaviour is specified" carries
the sentence this change updates ("the residual rate follows the arrival estimate's update rate" → the
displayed minute).

**Surface counted before the plan.**
surface: 1 production comparison in 1 engine file, 1 KDoc block, 1 guideline sentence, 1 spec requirement
modified with 2 scenarios added, 2 unit cases added, 2 device evidence files —
`tools/look.sh 'etaMillis / 1000'` printed `LOOK: 2 matches in 1 files` of
`auto/src/main/java/com/naviveylin/auto/navigation/NavigationTemplateMapper.kt` (both comparisons; only
`:386` is this item's template-rebuild gate) and `tools/look.sh 'hasStateChanged'` printed
`LOOK: 266 matches in 30 files`.

## What Changes

- **`auto/src/main/java/com/naviveylin/auto/navigation/NavigationTemplateMapper.kt`** — `hasStateChanged`
  compares the arrival estimate through the displayed minute (`etaMillis / 60_000`) at `:386`, and its KDoc
  states that granularity and the measurement behind it.
- **`auto/src/test/java/com/naviveylin/auto/navigation/NavigationTemplateMapperTest.kt`** — two cases: a
  sub-minute estimate shift is ignored; a shift across the displayed minute rebuilds.
- **`guidelines/BuildNative.md`** §10f — the template-rate check records that the residual rate follows the
  displayed minute, not the estimate's update rate.
- **`openspec/specs/car-host-fault-isolation/spec.md`** — the "Bounded host-facing traffic while not
  visible" requirement and two scenarios name the new case ids.

## Impact

- module `:auto`; no native, resource or manifest change. Additive, one comparison tightened.
- The arrival card keeps updating whenever the displayed minute or a distance bucket changes. The
  rollback is a one-line revert plus the test and prose.

## What this does not do

It does not change `hasTripChanged` (`NavigationTemplateMapper.kt:521`), which carries the same `/1000`
comparison for the trip/cluster publish — a separate host mutation with its own requirement ("Trip
publishing cadence") and no `Diag/HOST` line that separates it from the template rebuild. It is recorded
as a `NOTE`, not fixed here.
