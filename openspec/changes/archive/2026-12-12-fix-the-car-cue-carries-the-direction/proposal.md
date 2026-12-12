# Proposal — the car's instruction cue carries the whole instruction

## Why

On a motorway manoeuvre the car's instruction panel shows the manoeuvre's wording and never the signposted
destination ("A8 Richtung München"). The phone shows it. The wording is not the difference — both surfaces resolve
it from one `:core` function:

- phone: `app/src/main/java/com/naviveylin/ui/navigation/NextTurnOverlay.kt:100` draws two lines it owns,
  `instructionLines` → `ManoeuvreLabels.short` and `ManoeuvreLabels.leadsOnto`, both `maxLines = 2`.
- car: `auto/src/main/java/com/naviveylin/auto/navigation/NavigationTemplateMapper.kt:153` sets the **cue** to
  `ManoeuvreLabels.short` and `:158` sets the **road** to `ManoeuvreLabels.leadsOnto`.

**Root cause, one sentence:** the destination is carried in `Step.road`, a field the host is free not to draw, and the
cue — the field the routing card always draws — is deliberately kept free of it (spec `auto/navigation-view`, "The
target street carries the signposted destination"), so on the projection host the driver's only text is
"Rechts halten".

Evidence:

- androidx.car.app 1.7.0, `Step.Builder.setRoad`: *"Sets a text description of the road for the step. This value is
  primarily used for vehicle cluster and heads-up displays and may not appear in the navigation template."*
- Android's Navigation template design guide, routing card contents: *"the current step (icon, distance, and cue
  text)"* — the card lists no road line.
- The route description list, which draws the composed sentence as a `Row`'s own text
  (`NavigationTemplateMapper.kt:322`, `ManoeuvreLabels.description`), displays the destination — which is why the
  same route shows it in the overview and not in the panel.

What the driver sees of the highway instead is the reference alone: a `NAME_CHANGE` node's cue is
`Continue on A8 (A8)` (`ManoeuvreLabels.short` → `CONTINUE_ON` with the manoeuvre's `displayName`), and on a cluster
the road line is one small string that ellipsizes after the reference.

The unit suite is green today and stays green through the defect because it asserts the *fields* the app builds, and
the fields are right; the field the host renders is the one that carries nothing. The red case is therefore the
host-substitute assertion the requirement should have made: **the cue carries the destination**. On HEAD it reads
"Keep right" and fails.

Owning requirement: `auto/navigation-view`, "The instruction cue carries the whole instruction" — added by this
change, replacing "The target street carries the signposted destination".

## What Changes

- `NavigationTemplateMapper.stepForStep` sets the cue from `ManoeuvreLabels.description` — the manoeuvre plus what it
  leads onto, the string the route description list already shows — and keeps `setRoad` exactly as it is, for
  clusters and heads-up displays, which do draw a road line.
- Requirement delta in `auto/navigation-view`: **REMOVED** "The target street carries the signposted destination",
  **ADDED** "The instruction cue carries the whole instruction", **MODIFIED** "A roundabout exit is identified by its
  ordinal" (its parity scenario restated: the cue is the phone's two lines joined, not its first line).
- `guidelines/DesignCrossVariant.md` §8a gains the reason: the cue carries the whole instruction because the road
  field is host-optional.
- **Not changed**: `ManoeuvreLabels` (one wording set, both surfaces), the off-route cue, the lane guidance, the
  manoeuvre type and its glyph, the route description rows.

**BREAKING**: none. The cue grows from the manoeuvre alone to the manoeuvre plus its target, which is what the same
requirement already obliged every other surface to display. Rollback: revert the one `setCue` line; the delta's
requirement then reverts with it.

## Capabilities

**Modified Capabilities**: `auto/navigation-view` (three blocks: one removed, one added, one modified).

## Impact

- `auto/src/main/java/com/naviveylin/auto/navigation/NavigationTemplateMapper.kt` — one line in `stepForStep`, plus
  the comment above it.
- `auto/src/test/java/com/naviveylin/auto/navigation/NavigationTemplateMapperTest.kt` — the cue assertions of seven
  cases move to the composed wording; every `road` assertion stays.
- `openspec/specs/auto/navigation-view/spec.md` — via the delta.
- `guidelines/DesignCrossVariant.md` §8a — one clause.
- No phone file changes: the phone already draws both lines.
- `CarSessionSurface` (`app/src/main/java/com/naviveylin/platform/map/CarSessionSurface.kt:142`) shows the
  manoeuvre alone too; it is a phone surface that is not part of this defect and is filed separately.

surface: 1 production line, 7 test assertions, 1 requirement replaced, 1 guideline clause —
`grep -n 'setCue(ManoeuvreLabels' auto/src/main/java/com/naviveylin/auto/navigation/NavigationTemplateMapper.kt`
(one match, line 153), and `grep -c 'assertEquals("Keep right", step.cue' auto/src/test/java/com/naviveylin/auto/navigation/NavigationTemplateMapperTest.kt`
for the assertions the change rewrites.
