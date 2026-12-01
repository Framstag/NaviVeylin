# Design — one row rule, keyed on the mode

## Root cause

The street pill's placement and the map inset that reserves space below the vehicle are two readings of one
value — `state.activeFollowAnchor` — and that value is the **free-driving** preset whenever no route is
active. The pill's composable (`StreetNamePill.kt:80`) and the inset block (`MapCanvasScreen.kt:1039`) each
re-derive `fy == 0.9` from it, so the rule exists twice and neither copy knows which mode is on screen. In
BROWSE the preset frames nothing — the vehicle is at the centre — but both copies still move the pill to the
top and zero the bottom inset.

## The single fix

One pure function, `streetPillAtTop(mode, anchor)` (`StreetNamePill.kt`), the only place in the phone tree
that answers "does this row rule apply". It is `mode != MapMode.BROWSE && anchor.fy == 0.9`: the anchor
presets configure the driving modes only (`openspec/specs/map-modes/spec.md:70`), so BROWSE keeps the bottom
placement whatever preset the free-driving picker holds.

`FreeDrivingStreetPill` takes the `mode` it is placed in — a required parameter, so a new call site has to
state it rather than inherit an answer — and derives its placement from that function. The chrome band
passes `viewModel.mode`. The inset block in `MapCanvasScreen` calls the same function, so the inset and the
placement cannot disagree again.

## Blast radius

- `app/src/main/java/com/naviveylin/ui/map/StreetNamePill.kt` — the rule function and the pill's parameter.
- `app/src/main/java/com/naviveylin/ui/map/MapCanvasScreenChromeBand.kt` — one argument at the pill's call site.
- `app/src/main/java/com/naviveylin/ui/map/MapCanvasScreen.kt` — `pillAtTop` derived from the function.
- `app/src/test/java/com/naviveylin/ui/map/FreeDrivingStreetPillComposeTest.kt` — the six cases realigned to
  the new parameter, one case added for the mode boundary.
- `openspec/specs/current-road-info/spec.md` — via this change's delta only.
- `guidelines/UIPhoneMap.md §7` — one rule bullet; the archived §-to-issue table carries no row for that id, and
  the section's own heading (`## 7.`) is what the route resolves against.

The Android Auto labels keep their row rule (`StreetNameLabel.placementFor`): the car has one browse anchor
setting that it does apply, so no mode boundary exists there.

## Rollback

Revert the commit: the pill's placement returns to the mode-blind reading. Nothing is persisted, so no data
or setting outlives the revert.

## Alternatives eliminated

- **Pass a boolean `applyAnchorRow` from the call site.** It answers the same question at each of the two
  call sites instead of once, which is the duplication this change removes; a third call site would inherit
  the default and be wrong silently.
- **Key the rule on `state.followMode` instead of the mode.** `followMode` is the same source `MapMode`
  derives from, so it would agree today, but it leaves the rule unreadable at the place the mode is named and
  makes NAVIGATION (where the pill is not composed) the only mode it can be wrong about. The mode is the
  model the spec names.
- **Keep the free-driving picker out of `activeFollowAnchor` in BROWSE.** That is the follow *framing*, owned
  by the `smooth-follow` requirement the field was introduced for; changing it moves the camera in BROWSE and
  is a different item.
