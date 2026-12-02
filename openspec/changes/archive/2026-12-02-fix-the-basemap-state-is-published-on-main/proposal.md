# Fix: the basemap state is published on the main dispatcher

## Why

**Observed.** Issue #1024: `Scan main` is red at the sonar job's "Run unit tests" step
(`./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache`, 2327 tests, 1 failed):
`BasemapSectionComposeTest > installedShowsDeleteButton` fails with
`android.view.ViewRootImpl$CalledFromWrongThreadException: Only the original thread that created a view
hierarchy can touch its views`.

**Cause.** `BasemapViewModel` holds its UI state in one `MutableStateFlow` and writes it on whatever
dispatcher the caller happens to be on: the probe runs on `ioDispatcher`
(`app/src/main/java/com/naviveylin/ui/mapmanager/BasemapViewModel.kt:142`), the repository install's
progress and outcome arrive in a coroutine on `ioDispatcher` (`:267`), and the native download listener's
callbacks arrive on the download service's own thread (`:323`, `:327`, `:334`). `BasemapSection` collects
that state while it composes, so a write from any of those threads applies a snapshot on that thread and
the recomposition it triggers touches the view hierarchy from there — which is the exception the scan
reports. It is a race, which is why it survives a local run and lands on the scan.

The tree contradicts `guidelines/Design.md` §4 Threading: "native callbacks are marshalled to the main
thread through the ViewModel scope". The class already takes its IO dispatcher as an injectable field
(`:99`); the main-dispatcher hop is the one seam that was missing, so no case could state the rule.

- **root cause** — one sentence: every UI-state write that originates off the main thread (the probe's IO
  worker, the native download listener's own thread) is applied on the calling thread instead of on the
  main dispatcher.
- **red test** — two cases in `app/src/test/java/com/naviveylin/ui/mapmanager/BasemapSourceSelectionTest.kt`:
  `#theProbesResultIsPublishedOnTheMainDispatcher` (`:266`) and
  `#theDownloadCompletionsStateIsPublishedOnTheMainDispatcher` (`:293`). On HEAD both fail
  (`tests="10" failures="2"`, `evidence/red-on-head-BasemapSourceSelectionTest.xml`); with the change both
  pass (`tests="10" failures="0"`, `evidence/green-BasemapSourceSelectionTest.xml`) and the class the scan
  failed on passes too (`tests="5" failures="0"`,
  `evidence/green-BasemapSectionComposeTest.xml`).
- **surface** — 1 production file: `BasemapViewModel.kt`, one dispatcher field, two publish helpers and the
  nine write sites that were on a worker thread rerouted through them. 1 case file:
  `BasemapSourceSelectionTest.kt`, 2 cases added and the shared `viewModel(...)` helper parametrised with
  the probe's dispatcher. Counted with `tools/look.sh '_uiState.value =' --path app/src/main` before the
  change: 195 hits in 11 files, 5 of them in `BasemapViewModel.kt` — the two helpers this change adds and
  the three entry points it leaves alone.
- **scope** — the three writes this change leaves direct (`download`, `downloadRepositoryBasemap`, the
  error clear) are the ViewModel's UI entry points and already run on the main thread; rerouting them
  would make their state change asynchronous and is not what the scan reported.

## What Changes

- `app/src/main/java/com/naviveylin/ui/mapmanager/BasemapViewModel.kt` gains a `mainDispatcher` field and
  the two publish helpers `publish` / `publishFromCallback`; the nine UI-state writes that ran on a worker
  (probe, repository manifest, install progress and outcome, the native download listener's two callbacks)
  go through them. The three writes left direct are the ViewModel's main-thread entry points.
- `app/src/test/java/com/naviveylin/ui/mapmanager/BasemapSourceSelectionTest.kt` gains the two cases that
  state the rule and parametrises its `viewModel(...)` helper with the probe's dispatcher, so each case can
  put the worker work on a scheduler of its own.
- `openspec/specs/basemap-ui/spec.md` gains one requirement — "Basemap state is published on the main
  dispatcher" — whose two scenarios name those cases.

LOOP-ROUTE: guidelines/Design.md §4
