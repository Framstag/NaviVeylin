# Design — the car template rebuild buckets the arrival estimate

- LOOP-ROUTE: guidelines/BuildNative.md §10f

## Root cause

`hasStateChanged` (`auto/src/main/java/com/naviveylin/auto/navigation/NavigationTemplateMapper.kt:374`)
decides whether the car navigation template is rebuilt. Its distance terms compare the host's own rounding
(`displayedDistanceBucket`, `:377-378`, `:384-385`), but the arrival estimate was left at 1 s granularity
(`:386`, `old.etaMillis / 1000 != newState.etaMillis / 1000`), on the KDoc's ground that a shifted estimate
is displayed content (`:363-372`). The engine re-derives the estimate from every position update
(`ArrivalEstimateAgent.cpp:34-78`), so the gate was true on every ~1 Hz fix and the template — with its IPC
payload and lane image — was rebuilt per position update.

## The single fix

Compare the estimate through the minute the host displays: `old.etaMillis / 60_000 != newState.etaMillis /
60_000` at `:386`, and state that granularity in the KDoc. The app's own ETA text is a minute and a clock
time (`Diag/HOST: NOTIF post … text='in -- · arrive 02:15 · 9 min · 8,4 km'`,
`evidence/car-nav.logcat.txt`), so two estimates inside one minute render the same card and one rebuild at
the minute boundary is enough.

## Blast radius

One comparison in one `:auto` file, its KDoc, two unit cases, one guideline sentence and one capability
delta. A compiled file changes, so the gate runs `:auto`'s unit suite; no native build and no device recipe
change. The device flow that established the displayed granularity follows
`guidelines/BuildNative.recipes.md` §10a (build `:app:assembleAutomotiveDebug -Pandroid.injected.build.abi=x86_64`,
install on `emulator-5556`, start `androidx.car.app.activity.CarAppActivity`, deep-link `geo:`).

## Rollback

Revert the diff: the comparison returns to `/1000`, the two cases go, §10f and the delta revert. No data,
schema, native or device change is involved.

## Alternatives the evidence eliminated

1. **Keep `/1000` and publish the remaining time only on manoeuvre/step changes** — the item's fallback.
   The device run shows the ETA display carries the arrival clock and the distance, and the estimate is
   re-derived per fix; dropping the estimate from the gate the same way (`/60_000`) is the smaller change
   and keeps the arrival minute live, where a step-only publish would hold the arrival clock for a whole
   step.
2. **Change `hasTripChanged` in the same diff** — not eliminated as a defect, but out of this item's scope:
   the trip publish is a different host mutation with its own requirement ("Trip publishing cadence"). It is
   named below so the next reader does not have to find it.

## Not this change

`NavigationTemplateMapper.kt:521` (`hasTripChanged`) carries the same `/1000` comparison for the
trip/cluster publish. This item names the *template* rebuild rate, so the change leaves it.
