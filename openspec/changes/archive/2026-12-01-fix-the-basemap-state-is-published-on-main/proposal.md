# Fix: the basemap section's state is published on the main thread

- LOOP-ROUTE: guidelines/BuildEvidence.md §4d

## Why

**Observed.** The scan of main is red (issue #1024): the `sonar` job's step "Run unit tests"
(`./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache`) ended `2327 tests completed, 1 failed`, and the one
failure is

```
BasemapSectionComposeTest > installedShowsDeleteButton FAILED
    android.view.ViewRootImpl$CalledFromWrongThreadException: Only the original thread that created a view
    hierarchy can touch its views. Expected: SDK 36 Main Thread Calling: DefaultDispatcher-worker-5 @coroutine#15072
```

The stack's own frame is `com.naviveylin.ui.mapmanager.BasemapViewModel$refresh$1.invokeSuspend(BasemapViewModel.kt:136)`
— the statement that publishes the probe's result.

**The mechanism, in one sentence.** `refresh()` (`BasemapViewModel.kt:119-150`) probes the active source inside
`viewModelScope.launch(ioDispatcher)` and writes `_uiState` there, so the snapshot apply notification — and with it the
recomposition of the section that collects `uiState` — is executed on a `DefaultDispatcher` worker, which then
inserts/measure-invalidates nodes and so touches the view hierarchy from that thread.

**What the item delivers.** One main-thread publish for the whole ViewModel. A `mainDispatcher` seam beside the
existing `ioDispatcher` seam, and two helpers over it: `publish` (suspend, for the probe and install bodies) and
`publishFromCallback` (for the native `MapDownloadListener`, which is not a coroutine). Every state change the
ViewModel makes off the main thread takes one of them: the source probe (`:136`), the repository probe (`:164`), the
repository install's progress and outcomes (`:252`, `:273`, `:278`, `:282`), the shipped provider's listener
(`:303`, `:310`) and the delete's failure row (`:375`). The two publishes that already run on the caller's (main)
thread are left as they are.

**This is the project's recorded remedy for this shape** — `guidelines/BuildEvidence.why.md` §4e: "The same shape was
fixed for the road-info lookup's publish, which now hops with `withContext(Dispatchers.Main)`". A state written from a
background publisher is not a Compose-state question but a threading one: the collector is not the only reader, the
snapshot apply is.

**What it does not change.** No user-facing behaviour, no layout, no state shape: the same values reach the same
`BasemapUiState` in the same order. The section renders what it rendered before, on the thread that owns the view
hierarchy.

**Guard.** `BasemapSourceSelectionTest#theProbesResultIsPublishedOnTheMainDispatcher` drives the probe on an
`Unconfined` "io" dispatcher and a `StandardTestDispatcher` main, and asserts that nothing is published before the main
dispatcher runs — the invariant, not the race. On the unfixed revision the value is already `Available` at that
assertion, so the case is red there and green here.
