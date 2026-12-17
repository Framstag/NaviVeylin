# Tasks — the navigation hint names the place the route passes

- LOOP-ROUTE: guidelines/UI.md §6

## 1. The instruction

- [x] 1.1 The instruction model carries what the manoeuvre passes, resolved once from the route's geometry.
      `:core` `passedPlaceFrom(route, step)` selects the last named `RouteStep.poi` of the leg that ends at the
      manoeuvre; `InstructionLines.passes` carries it, worded by `ManoeuvreLabels.passing` (`ManoeuvreLabel.PASSING`,
      `nav_passing` in both `strings.xml`).
- [x] 1.2 A manoeuvre that passes nothing carries no clause. `passedPlaceFrom` returns `null`, `passing` returns
      `null`, and the cue is today's text byte for byte.
- [x] 1.3 The phone's line and the car's hint render the field; neither re-derives it.
      `NextTurnOverlay` renders `lines.passes` as its third line (`nextTurnPassedPlace`) from `navState.steps`;
      `NavigationTemplateMapper.routingInfoFromState` passes `passedPlaceFrom(state.steps, current)` into
      `stepForStep`, whose cue appends `ManoeuvreLabels.passing`.

## 2. Cases

- [x] 2.1 `app: GuidancePlaceHintTest#aTurnNamesThePlaceItPasses` — the place's name, the phone's third line and the
      car's cue, plus the guard that the record stays a fact (`isDataOnly`, no row).
- [x] 2.2 `app: GuidancePlaceHintTest#aTurnPassingNothingCarriesNoClause` — no clause, no node, today's cue.
- [x] 2.3 Revert-check: dropping the field fails 2.1. `passedPlaceFrom` returned to `null` and the suite re-run —
      `tests=2 failures=1`, `expected:<Bahnhof> but was:<null>` (`evidence/red-guidance-place.xml`); restored, the
      same two cases are `tests=2 failures=0` (`evidence/green-guidance-place.xml`).

## 3. Documents and evidence

- [x] 3.1 `guidelines/UI.md` §6 names the shared field: one `:core` selection and one wording, rendered by both
      variants.
- [x] 3.2 `openspec validate the-navigation-hint-names-what-the-route-passes --strict` passes.
- [x] 3.3 The gate's log over this change is `evidence/gate.log` under the archive — copied there as the gate's
      last step, the one write a completed change still allows.

## Surface

surface: 8 guidance-word files changed, 2 cases added, 0 rewritten, 0 fixtures realigned —
`./tools/look.sh 'passedPlaceFrom|ManoeuvreLabel\.PASSING|nav_passing' --files` (19 matches in 11 files with the
change applied; before it the same look matched none, because the capability is absent).
