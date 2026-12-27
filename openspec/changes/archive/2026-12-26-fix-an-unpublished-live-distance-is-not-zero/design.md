# Design — fix-an-unpublished-live-distance-is-not-zero

## Context

`RouteStep.remainingMeters` (`core/src/main/java/com/naviveylin/core/guidance/ManoeuvreTurnTypes.kt:38`) is the
one accessor every guidance surface reads a live step's distance through: the phone next-turn overlay
(`NextTurnOverlay.kt:99`), the car session surface on the phone screen (`CarSessionSurface.kt:128`), the
turn-proportional auto-zoom (`MapCanvasViewModelFollowWiring.kt:538`) and the host instruction panel and trip
estimate (`NavigationTemplateMapper.kt:270,284,445`). It returns `remainingDistance ?: 0.0`, so an unpublished
progress reads as a known zero on every surface at once.

## Root Cause

The accessor spends a numeric value — zero — as the unknown sentinel. The step model already distinguishes the
two facts: `remainingDistance` is `null` (or `NaN`) when the engine has not reported progress yet, and the
step's own `legDistance` is the distance to its manoeuvre the route description list already shows
(`NavigationDetailsOverlay.kt:193`). An unpublished live distance is therefore not a zero; it is a step whose
distance the route list knows and the overlay does not.

## Single Fix

`remainingMeters` takes `remainingDistance?.takeIf { !it.isNaN() } ?: legDistance`. A published finite value —
including a real `0.0` at the manoeuvre — is returned unchanged; `null` and `NaN` fall back to the step's own
`legDistance`. No call site changes, because every surface already reads the accessor.

## Blast Radius

One accessor body in `:core`, four call sites that keep their code, four `:core` cases. The auto-zoom turn
boost now reads a real `legDistance` instead of a fabricated `0.0` for an unpublished step, which lowers a
spurious maximum boost rather than raising one; a published step is unchanged.

## Alternatives Eliminated

- **Render the unknown as `"--"` on the surfaces.** That would extend the notification's zero/unknown rule
  (`navigation-ongoing-notification` — "A known zero distance is not an unknown distance") to the overlay, but
  it needs a new placeholder path in the three surfaces the accessor serves and it leaves the overlay and the
  route description list disagreeing on the *same* manoeuvre — the exact symptom item #46 reports.
  `next-turn-overlay` — "Distance display" also promises a distance formatted in meters or kilometers, not a
  placeholder.
- **Change only `NextTurnOverlay`.** The car session surface and the host instruction panel read the same
  accessor and carry the same fabricated zero; a surface-local fix would leave them behind.
- **Keep `?: 0.0`.** `next-turn-overlay` — "Distance display" forbids `0 m` while the manoeuvre is still ahead;
  the accessor is where that value is fabricated.

## Rollback

Restore `get() = remainingDistance ?: 0.0`.

## Verification

The red-on-HEAD case set (`tests=4 failures=2`, 2026-12-26T21:35:05.678Z) turns green (`tests=4 failures=0`,
2026-12-26T21:35:23.161Z) — an absent and a `NaN` distance each fall back to the leg distance, a published
distance and a known `0.0` are shown unchanged — and one revert-check mutation (`?: legDistance` → `?: 0.0`)
makes the absent and `NaN` cases fail for the expected reason, then the restored tree runs green again
(`tests=4 failures=0`, 2026-12-26T21:35:45.158Z). The build gate runs once for the changed `:core` file.
