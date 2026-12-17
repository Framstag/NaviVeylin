# The navigation hint names the place the route passes

Re-authored 2026-12-16 from the item: the first version of this change was lost with the untracked
`openspec/changes/` directory it lived in.

## Why

A turn's hint names what the driver passes — a place, a street, a river — and today it names only the manoeuvre, so the
one thing that tells two similar turns apart is missing from the line a driver hears and reads.

The record is already there end to end and no surface reads it. The router attaches it
(`RoutePostprocessor::POIsPostprocessor`, the stylesheet's `routingPOI` group within 30 m of the route),
`RouteStepCollector::OnPOIAtRoute` fills `step.poi`, `core/src/main/java/com/naviveylin/core/guidance/RouteStepGuidance.kt:127`
(`copy.poi = step.poi`) keeps it on the announced step — and `manoeuvreFromStep`
(`core/src/main/java/com/naviveylin/core/guidance/Manoeuvre.kt`) drops it, so `InstructionLines`
(`app/src/main/java/com/naviveylin/feature/navigation/InstructionLines.kt`) carries two lines and the car's cue
(`auto/src/main/java/com/naviveylin/auto/navigation/NavigationTemplateMapper.kt`, `setCue`) carries the same two. The
missing capability is the selection over the published steps plus its one wording; nothing native changes.

The acceptance scenario is the red case. With the selection absent (it returned `null`) the case fails on the
assertion, not on the compiler — `app: GuidancePlaceHintTest#aTurnNamesThePlaceItPasses`, XML
`tests=2 failures=1` (2026-12-16T22:34:18.417Z), `expected:<Bahnhof> but was:<null>`; the green run of the same two
cases is `tests=2 failures=0` (2026-12-16T22:34:42.563Z). Both XMLs are in this change's `evidence/`.

## What changes

1. **The hint carries the object the route passes** at that manoeuvre, resolved from the route's own geometry.
2. **A manoeuvre that passes nothing keeps the manoeuvre-only text**, so the new value is an addition and never an empty
   clause.
3. **The car's hint and the phone's instruction line read the same value**, so the two surfaces cannot name different
   things for one turn.

## Impact

- The route instruction model (the hint's fields), the phone instruction line and the car's template text.
- Cases: a turn passing a named place, a turn passing none, and the two surfaces agreeing.

## surface

surface: one turn's hint on both surfaces — `bash ./gradlew :app:testMobileDebugUnitTest --tests '*GuidancePlaceHintTest*'`
