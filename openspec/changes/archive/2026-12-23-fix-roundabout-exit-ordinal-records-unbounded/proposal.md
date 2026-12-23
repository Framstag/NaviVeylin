# Proposal — fix-roundabout-exit-ordinal-records-unbounded

## Why

Item #135, class `improvement`, carrying the owner's recorded decision of 2026-12-21T15:50:35Z:
option (a) — keep `carriesExitNumber` unbounded and record the reason beside it.

**Root cause (one).** The guard `carriesExitNumber` in
`auto/src/main/java/com/naviveylin/auto/navigation/NavigationTemplateMapper.kt:120` bounds the
roundabout exit ordinal at the bottom only (`step.exitOrdinal > 0`), while the number-bearing maneuver
types it selects (`maneuverTypeForStep`) have no documented upper bound
(`Maneuver.Builder.setRoundaboutExitNumber` documents `@IntRange(from = 1)` and no maximum), and the
code states no reason for the absence — so the next reader cannot tell whether the omission is
deliberate or an oversight without re-deriving the evidence.

**Red case — the absence the delta removes.** A non-defect has no failing JUnit case, so the red case
is the structural probe over the file on the base commit (`evidence/red-probe-head.log`):

```
$ tools/look.sh 'upper bound|unbounded|clamp' --path auto/src/main/java/com/naviveylin/auto/navigation/NavigationTemplateMapper.kt
LOOK: 0 matches in 0 files of ... for 'upper bound|unbounded|clamp'
exit=1
```

Taken 2026-12-23T12:20:26Z at `aaa7f92907f481db88c344719c2e4c4aa19ab77c`: the file carries no recorded
bound or explanation beside the guard. The green probe (`evidence/green-probe.log`) matches the
recorded reason.

**Owning requirement.** `openspec/specs/roundabout-renderer/spec.md` — "The number SHALL be legible at
the smallest size any surface draws the symbol"; and `openspec/specs/auto/navigation-view/spec.md` —
"A roundabout exit maneuver carries the exit number". No requirement contradicts either bound: D6's
"set both" keeps the exit identified by our own numbered glyph regardless, so this delta changes no
requirement and introduces no spec id; the change carries `skip_specs: true` and
`tools/feature-list/specs.json` gains no row.

**Recorded decision (2026-12-21T15:50:35Z).** Option (a): keep `carriesExitNumber` unbounded — the
numbered glyph fits any ordinal without clipping and the host rendering is unobservable; record the
reason beside `carriesExitNumber`.

The evidence behind the choice: the measured glyph shrinks any number to fit the ring and never clips
it (ordinal 112 → 48×24 px inside a 57 px inner diameter;
`app(device): RoundaboutExitGlyphDeviceTest`); `desktop-head-unit` is refused by the shell allowlist
and is the AOSP reference renderer rather than Google's projection host (design D6 of the archived
`fix-roundabout-exit-number`), so the host's bound cannot be observed; and the two-digit alternative
cites only a size-dependent legibility measurement (ordinal 112 measures 0.250 of the symbol's edge at
48 px but 0.143 at the phone overlay's 168 px, below the 0.16 floor ordinals 1/3/12 hold to), so it is
a judgement rather than a measurement.

**Route.**

LOOP-ROUTE: guidelines/DesignCrossVariant.md §8a

guidelines/DesignCrossVariant.md section 8a "The car host path and the surface" owns the
car `NavigationTemplateMapper` host maneuver contract, including the roundabout exit number supplied
to the host and the app's own glyph (`guidelines/DesignCrossVariant.md:86`). The section already
states the both-supplied rule and owes no edit: this delta records the reason beside the guard that
implements it.

## What Changes

- `auto/src/main/java/com/naviveylin/auto/navigation/NavigationTemplateMapper.kt` — extend the KDoc of
  `carriesExitNumber` (`:101`-`:120` after the change) with the recorded decision and the reason the
  ordinal has no upper bound: the host API's lower-bound-only range, the app's glyph fitting any
  ordinal without clipping, the unobservable host rendering, and why a two-digit clamp is rejected as a
  size-dependent judgement. The stale claim that the app supplies no icon for a numbered exit is
  corrected in the same KDoc: `stepForStep` supplies both the number and the icon.
- No behaviour, no signature, no resource, no spec delta. No test asserts a comment.

**Surface.** `./tools/look.sh 'carriesExitNumber'` reports 5 matches in 4 files; the only production
site is `NavigationTemplateMapper.kt:120` (`:157` calls it), and the other matches are archived
evidence and the earlier change's `tasks.md`. Surface: 0 cases added, 0 rewritten, 0 fixtures realigned.
