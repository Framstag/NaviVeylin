# Fix: the phone street pill reads the mode, not just the anchor

## Why

Issue #37: in BROWSE the phone map's street pill lifts to the top of the screen for a preset BROWSE does not
apply. `MapCanvasScreen.kt:1039` derives `val pillAtTop = state.activeFollowAnchor.fy == 0.9` and
`app/src/main/java/com/naviveylin/ui/map/MapCanvasScreenChromeBand.kt:343` hands the same
`state.activeFollowAnchor` to `FreeDrivingStreetPill` (`StreetNamePill.kt:59`), which the band composes
whenever `!navState.isNavigating` (`:340`) — BROWSE included. That field is the **free-driving** preset
whenever no route is active (`MapCanvasViewModelFollow.kt`, `if (isNavigatingNow()) routingAnchor else
freeDrivingAnchor`), so a bottom-row free-driving preset (bottom-center, bottom-left, bottom-right,
bottom-far-left, bottom-far-right) parks the pill at the top in BROWSE too, and zeroes the bottom inset it
owes (`MapCanvasScreen.kt:1043`, `bottom = … if (pillAtTop) 0 else overlayPillInset`).

The tree contradicts `openspec/specs/map-modes/spec.md:70` — requirement "Browse re-center": "BROWSE framing
SHALL NOT apply the vehicle anchor presets ("Vehicle position"): those configure the driving modes only."
In BROWSE the vehicle sits at the centre of the map, so the pill cannot cover it and needs no top
placement. The pill's own requirement, `openspec/specs/current-road-info/spec.md:93`, states the row rule
under the GIVEN "the phone map is visible and no route is active" — BROWSE included — so the delta below
narrows that requirement to the driving modes; the pill's requirement is where the row rule is written, and
it says nothing about which mode applies it.

- **root cause** — the pill's row rule is derived from `state.activeFollowAnchor` alone, a field that carries
  the free-driving preset whenever no route is active, so the rule cannot tell FREE_DRIVE (where the preset
  frames the vehicle off-centre and the pill must move) from BROWSE (where it frames nothing); both call
  sites — the placement in `FreeDrivingStreetPill` and the inset in `MapCanvasScreen` — read the same
  mode-blind value, so the two agree with each other and both disagree with the mode.
- **red case** — `FreeDrivingStreetPillComposeTest#browseKeepsPillAtBottomForBottomRowAnchor` fails once the
  production guard is mutated (`mode != MapMode.BROWSE` read as `true`, i.e. the row rule ignores the mode):
  XML `tests="7" failures="1"`, `evidence/red-mutation-FreeDrivingStreetPillComposeTest.xml`; restored, the
  same seven cases pass (`tests="7" failures="0"`,
  `evidence/green-FreeDrivingStreetPillComposeTest.xml`). On the base commit the class cannot compile: the
  `mode` parameter the case names does not exist there — which is why the falsification is a mutation of the
  guard rather than a run against the base, the same form
  `openspec/changes/archive/2026-11-28-fix-the-quick-sheet-holds-the-mode-live-controls` records.
- **route** — `guidelines/UIPhoneMap.md §7` (Phone map modes; the archived §-to-issue table carries no row for it),
  the section that states which mode applies what; the delta below adds the rule that no BROWSE overlay reads a
  driving-mode preset. The citation stands on the heading itself, which the section carries as `## 7.`
- **surface** — `tools/look.sh 'fy == 0.9'` names 17 matches in 11 files; two of them are the phone's
  (`MapCanvasScreen.kt:1039`, `StreetNamePill.kt:80`) and are the two this change rewrites, one phone case
  file is rewritten (`FreeDrivingStreetPillComposeTest.kt`, 6 cases realigned, 1 case added) and the rest are
  the Android Auto row rule (`StreetNameLabel.kt:55`, `MapScreen.kt:231`, `FreeDrivingScreen.kt:463`), which
  this change does not touch: the car has one browse anchor setting, so there is no mode boundary to read.
- **scope** — cosmetic: the pill and the re-center button do not overlap today. The finding's part (b) (the
  off-screen vehicle cue) is #725, a separate item.

LOOP-ROUTE: guidelines/UIPhoneMap.md §7 (no row in the archived §-table — the section is not among the imported ones)
