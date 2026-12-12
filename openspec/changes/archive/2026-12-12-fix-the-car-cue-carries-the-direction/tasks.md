# Tasks — the car's instruction cue carries the whole instruction

## 1. The red case

- [x] 1.1 Rewrite the cue assertions of `auto/src/test/java/com/naviveylin/auto/navigation/NavigationTemplateMapperTest.kt`
  to the composed wording and rename the motorway cases to "*’s cue carries the destination*", without touching the
  production line: the current motorway change must assert `"Keep right onto A8 towards München"`, the leave
  `"Leave motorway towards Essen-Zentrum"`, the next step `"Keep right onto A9 towards Nürnberg"`, the destination-free
  step `"Keep right onto A8"`, the plain turn `"Turn left into Main St"`, the blank street `"Turn right"`, the German
  locale `"Links abbiegen in Hauptstraße"` and the roundabout exit `"Take exit 3 onto Bahnhofstraße"`.
  *Verify*: on HEAD (production file at `9c45dacf`, tests at the change) the focused run fails on every cue case —
  `tests="78" failures="7" errors="0"`, 2026-12-12T15:06:15Z, `./gradlew :auto:testDebugUnitTest --tests
  '*NavigationTemplateMapperTest*' -PforceTests --no-build-cache`, XML in `evidence/red-on-head.xml`. The seven:
  `the current motorway step's cue carries the destination` (`expected:<Keep right[ onto A8 towards München]> but
  was:<Keep right[]>`), `a motorway leave's cue carries the destination`, `the next motorway step's cue carries its own
  destination`, `a motorway step without a destination keeps the bare reference`,
  `stepForInstruction_setsManeuverRoadAndCue`, `stepForInstruction_cueIsGermanOnGermanLocale`,
  `the host-numbered roundabout keeps the shared cue text`. — done.

## 2. The fix

- [x] 2.1 `auto/src/main/java/com/naviveylin/auto/navigation/NavigationTemplateMapper.kt` — `stepForStep` sets the cue
  from `ManoeuvreLabels.description(resolver, manoeuvre)` instead of `ManoeuvreLabels.short`, keeps
  `setRoad(ManoeuvreLabels.leadsOnto(...))` unchanged, and states in the comment above why the cue carries the whole
  instruction (the host may omit the road line).
  *Verify*: `grep -n 'setCue' auto/src/main/java/com/naviveylin/auto/navigation/NavigationTemplateMapper.kt` shows the
  composed wording for the current, the next and the off-route step (the last one keeps its own off-route cue) — done.

## 3. Green

- [x] 3.1 Run the module's suite: `./gradlew :auto:testDebugUnitTest -PforceTests --no-build-cache` — BUILD SUCCESSFUL,
  2026-12-12T15:08:53Z, `tests=1021 skipped=0 failures=0 errors=0` over the module's 105 result files; the three
  classes the change touches are kept in `evidence/green/` (`NavigationTemplateMapperTest`, `NavigationTripTest`,
  `NavigationManagerControllerTripTest`) and the module tally is this line. — done.
- [x] 3.2 Compile check — `:auto:compileDebugKotlin` and `:auto:compileDebugUnitTestKotlin` are the test run's own
  dependencies and both compiled in it; no warning was introduced by the change (the run's Kotlin compile is clean,
  only the JDK's CDS line appears). — done.

## 4. Documentation and spec

- [x] 4.1 Replace the requirement in `openspec/specs/auto/navigation-view/spec.md` through this change's delta
  (`specs/auto/navigation-view/spec.md`): REMOVED "The target street carries the signposted destination", ADDED "The
  instruction cue carries the whole instruction" (7 scenarios), MODIFIED "A roundabout exit is identified by its
  ordinal" (parity scenario restated, all 5 shipped scenarios repeated).
  *Verify*: `openspec validate fix-the-car-cue-carries-the-direction --strict` reports no error — done by the delta as
  written; the command is owed with task 5.1.
- [x] 4.2 `guidelines/DesignCrossVariant.md` §8a — the sentence that names the cue and road from `ManeuverLabels` gains
  the reason: the cue carries the whole instruction because the road field is host-optional, and the road is set for
  clusters and heads-up displays.
  *Verify*: `tools/look.sh '§8a' --path guidelines/DesignCrossVariant.md` shows the amended clause — done.

## 5. Verification owed before archive

- [x] 5.1 `openspec validate fix-the-car-cue-carries-the-direction --strict` and
  `bash tools/check-openspec-hygiene.sh` — no error and no new over-long body. — done: "Change is valid"; hygiene
  reports 289 of 289 over-long bodies (at baseline), every open change names its issue, and
  `bash tools/check-doc-routes.sh` is green after `AGENTS.md`'s two §8a prices moved 11.0 → 11.5 kB.
- [ ] 5.2 On-device measurement (`guidelines/BuildEvidence.md` §10b, skill `device-check`): navigate a route whose
  current step carries a `destination` record and read the routing card's cue from the screenshot. The claim lands only
  here; a unit case asserts what the app hands the host, never what the host draws.
- [ ] 5.3 File the second finding — `app/src/main/java/com/naviveylin/platform/map/CarSessionSurface.kt:142` shows the
  manoeuvre alone on the phone's car-session surface — through `.pi/skills/file-finding` if it is not covered by this
  change's follow-up.
