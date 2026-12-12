# Design — the car's instruction cue carries the whole instruction

## Root cause

`NavigationTemplateMapper.stepForStep` splits the instruction over two host fields: the cue takes
`ManoeuvreLabels.short` and the road takes `ManoeuvreLabels.leadsOnto`
(`auto/src/main/java/com/naviveylin/auto/navigation/NavigationTemplateMapper.kt:153,158`). The split is deliberate and
specified — `auto/navigation-view`, "The target street carries the signposted destination" ends with *"SHALL keep the
manoeuvre instruction itself free of the destination"*. The requirement rests on the assumption that the host draws
the road. It does not have to: `Step.Builder.setRoad` documents the field as *"primarily used for vehicle cluster and
heads-up displays and may not appear in the navigation template"*, and the Navigation template design guide lists the
routing card's contents as the icon, the distance and the cue text — no road line. So on the projection host the one
string drawn is the manoeuvre alone.

## Why the phone is unaffected

The phone does not hand the split to a host. `NextTurnOverlay.kt:100` reads `instructionLines`, which returns
`ManoeuvreLabels.short` and `ManoeuvreLabels.leadsOnto` as two composables it owns, each `maxLines = 2` with
`TextOverflow.Ellipsis` (`NextTurnOverlay.kt:113-124`). Both surfaces word the same manoeuvre from the same function;
only the carrier differs.

## Alternatives the evidence eliminated

- **"The two variants word the manoeuvre differently."** Impossible: `InstructionLines.kt:27` and
  `NavigationTemplateMapper.kt:158` both call `ManoeuvreLabels.leadsOnto`, whose doc states the car's panel is one of
  its two readers.
- **"The step carries no destination record, so there is nothing to show."** Impossible on the reported route: the
  car's own route description list draws `ManoeuvreLabels.description` (`NavigationTemplateMapper.kt:322`) for the same
  `Manoeuvre` objects read from the same `NavigationState` and shows the destination, so `destination` and
  `carriesDestination` are both satisfied.
- **"The road line is truncated."** Not the cause: a truncated line reads "A8 towa…", and the report is the bare
  reference. Truncation stays a real limit of the road line — it takes one plain string with no length variants — and
  is one more reason the direction must be in the cue, which is the widest text element of the card.
- **"The cue field is too small."** Not an alternative but the same fact seen from the other side: the cue is the only
  text the card draws, and today it carries the manoeuvre alone.

The root cause is one: the destination's carrier is a host-optional field. A fix that keeps it there cannot be
verified from this repository at all.

## The single fix

`stepForStep` sets the cue from `ManoeuvreLabels.description` — the string the route description row already shows,
"Rechts halten auf A8 Richtung München" / "Auffahren auf A8 Richtung München" / "Ausfahrt 3 auf Bahnhofstraße" — and
keeps `setRoad(leadsOnto)` unchanged for the displays that do draw a road line.

Rejected: `Step.Builder(CarText)` with length variants (short = the manoeuvre, long = the composed instruction). The
host *"will pick the variant that best fits the screen"*, and nothing binds it to prefer a longer one; resting the
requirement on a host preference is the failure mode being repaired. The composed string is also no longer than what
Google's own navigation apps put in the cue ("Turn right onto Main St").

Accepted cost: where a host draws both fields the driver reads the target twice ("Turn left into Main St" above
"Main St"). `road` is not dropped, because clusters and heads-up displays read it and have no cue to fall back on.

## Threading and lifecycle

None touched. `stepForStep` is a pure mapping over an immutable `RouteStep`, called while the template is built on the
main thread (`NavigationScreen.buildTemplate`); it allocates one more string and holds no state.

## Verification

- Unit, `auto: NavigationTemplateMapperTest`: the cue of a motorway change, a motorway leave, a next step, a motorway
  step without a destination, a plain turn and a roundabout exit each assert the composed wording; each `road`
  assertion stays, so the cluster-facing field is still pinned.
- Red on HEAD: the case "the current motorway step's cue carries the destination" asserts
  `"Keep right onto A8 towards München"` against HEAD's `"Keep right"` and fails before the fix. The rest of the suite
  is green on HEAD and stays green.
- On device, and this is the only place the claim lands: the routing card of the projection host must show the
  destination in the cue. The measurement is the card's text read from a device screenshot of a route whose step
  carries a `destination` record (`guidelines/BuildEvidence.md` §10b for the car session, `device-check` for the run).
  A unit test cannot assert what a host draws — that is the gap this change exists to close, so the case is a
  host-substitute assertion and the device run is the evidence that the substitute was right.
- No diagnostics line is owed: the claim touches no coordinate and no geometry.

## Blast radius

- One production line (`setCue`) plus its comment; `Maneuver` type, glyph, exit ordinal, lanes, distances, the
  off-route panel and the route description rows are untouched.
- Seven cue assertions in the test file; no fixture changes, no new fixture.
- Spec: one requirement replaced (REMOVED + ADDED, because the requirement is named for the carrier it moves) and one
  modified (its parity scenario names which phone string the cue equals).
