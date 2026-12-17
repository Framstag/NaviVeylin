# Design — the navigation hint names the place the route passes

## The shape, in one paragraph

The instruction carries what the manoeuvre passes, resolved once from the route, and every surface renders that field
rather than re-deriving the name from the map.

## Decisions

### D1 — the value is part of the instruction, not of the view

A view that resolves the name reads the map again, and the two surfaces would drift by construction.

### D2 — absent means absent

A manoeuvre that passes nothing carries no clause: the hint reads as it reads today rather than "passing (none)".

### D3 — one rendering rule for both surfaces

The phone's line and the car's text render the same fields; the car's template is shorter, not different.

### D4 — the leg the driver is on, not the next one

The place named is the last named record of the leg that **ends** at the manoeuvre (`passedPlaceFrom`, over the
published steps): what the route passes on the road the driver is on, which is the confirmation the item asks for.
A record beyond the manoeuvre belongs to the next leg, and a record of an earlier leg is already behind.

## Blast radius and rollback

Eleven files: the selection (`core/.../guidance/RouteStepGuidance.kt`) and its wording (`ManoeuvreLabel`,
`ManoeuvreLabels`, `ContextStringResolver`, the two `strings.xml`), the phone's model and line
(`InstructionLines.kt`, `NextTurnOverlay.kt`) with its call site (`MapCanvasScreenChromeBand.kt`), the car's cue
(`NavigationTemplateMapper.kt`) and the guideline rule that names the shared value (`guidelines/UI.md` §6); plus one
case file. The rollback is one body: returning `null` from `passedPlaceFrom` restores both surfaces to today's text
byte for byte — the red run in `evidence/red-guidance-place.xml` is exactly that rollback.

## Alternatives eliminated

- **Resolve the name in each surface.** Two derivations, two answers.
- **Always name the next manoeuvre's place.** It is the other turn's information.

## Risks and their bounds

- **A place name that is very long** is the row's existing truncation problem, not a new one: the car's template bounds
  the text and the phone's line ellipsises.

## Open decisions

none
