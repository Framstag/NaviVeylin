# Proposal — fix-an-unpublished-live-distance-is-not-zero

- LOOP-ROUTE: guidelines/UIPhoneMap.md §8

## Why

Item #46, class `improvement`. Its last unconfirmed finding is the distance-source divergence the 2026-09-15
device pass saw: "the next-turn overlay showed **"0 m"** while the route panel showed **"40 m"** for the *same*
turn … — check for a distance-source divergence (overlay vs panel step distance)".

**Root cause, one sentence.** `RouteStep.remainingMeters`
(`core/src/main/java/com/naviveylin/core/guidance/ManoeuvreTurnTypes.kt:39`) collapses a live step whose
`remainingDistance` the engine has not published yet (`null` or `NaN`) into `0.0`, so every surface that reads
the accessor — the phone next-turn overlay, the car session surface and the host instruction panel — renders a
fabricated `0 m` for a manoeuvre that is still ahead, while the route description list shows that same step's
leg distance.

**Red case — the case the delta owns.** `RemainingMetersTest` is the guard this delta adds, and it is red on
HEAD's behaviour. Run on the base `fe36d1ff0e30574df6fda7504ff9e7a08970fe9f` at 2026-12-26T21:35:05Z:

```
RemainingMetersTest > an absent live distance falls back to the step's own leg distance, never 0 m FAILED
    java.lang.AssertionError: expected:<40.0> but was:<0.0>
        at com.naviveylin.core.guidance.RemainingMetersTest.an absent live distance falls back to the step's own leg distance, never 0 m(RemainingMetersTest.kt:36)
RemainingMetersTest > a NaN live distance falls back to the step's own leg distance, never 0 m FAILED
    java.lang.AssertionError: expected:<40.0> but was:<NaN>
        at com.naviveylin.core.guidance.RemainingMetersTest.a NaN live distance falls back to the step's own leg distance, never 0 m(RemainingMetersTest.kt:46)
```

XML (`evidence/red-on-head.xml`): `tests="4" skipped="0" failures="2" errors="0"
timestamp="2026-12-26T21:35:05.678Z"`.

**The requirement the defect contradicts.** `openspec/specs/next-turn-overlay/spec.md` — "Distance display":
the overlay SHALL NOT display `0 m` while the manoeuvre is still ahead. The owning guideline is
`guidelines/UIPhoneMap.md` §8, "Phone navigation overlay sizing (driver-seat readability)", whose source spec is
`next-turn-overlay` and whose rule the overlay's turn-distance label is read against; the value rule itself
lives in the capability spec, so this change edits the spec and owes no guideline edit.

**Surface counted before the plan.**
surface: 1 accessor body changed in 1 `:core` file, 4 cases in 1 `:core` test file, 1 spec delta, 1
`tools/feature-list/specs.json` row —
`tools/look.sh 'remainingMeters' --path core/src/main` prints `LOOK: 1 match in 1 file`,
`tools/look.sh 'remainingMeters' --path app/src/main` prints `LOOK: 8 matches in 3 files` (call sites only,
unchanged) and `tools/look.sh 'remainingMeters' --path auto/src/main` prints `LOOK: 8 matches in 1 file` (call
sites only, unchanged).

## What Changes

- **The accessor falls back to the step's own leg distance.** `remainingMeters` returns the engine's published
  `remainingDistance` when it has one and the step's `legDistance` when it does not (absent or `NaN`). A
  surface then shows a distance to the manoeuvre rather than a fabricated `0 m`, and the overlay and the route
  description list read the same value for the same step.
- **A published value is unchanged**, so the counting-down case and the reroute cases keep their meaning.

## Impact

- `core/src/main/java/com/naviveylin/core/guidance/ManoeuvreTurnTypes.kt` — the `remainingMeters` accessor and
  its doc comment.
- `core/src/test/java/com/naviveylin/core/guidance/RemainingMetersTest.kt` — the red case and its siblings.
- The call sites keep their code and read the corrected accessor: `app/src/main/java/com/naviveylin/ui/navigation/NextTurnOverlay.kt`,
  `app/src/main/java/com/naviveylin/mapoverlay/CarSessionSurface.kt`,
  `app/src/main/java/com/naviveylin/mapstate/MapCanvasViewModelFollowWiring.kt` and
  `auto/src/main/java/com/naviveylin/auto/navigation/NavigationTemplateMapper.kt`.
- Spec delta: `next-turn-overlay` (added requirement).

## Additive or breaking

Additive: only the value shown when the engine published none changes; a published distance is shown unchanged.

## Rollback

Restore `get() = remainingDistance ?: 0.0`. The red case fails again with `expected:<40.0> but was:<0.0>` and
the overlay freezes at `0 m` until the engine publishes the first step.
