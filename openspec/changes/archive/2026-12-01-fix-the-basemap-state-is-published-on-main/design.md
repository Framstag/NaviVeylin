# Design — one main-thread publish for the basemap ViewModel

- LOOP-ROUTE: guidelines/BuildEvidence.md §4d

## D1 The seam

`BasemapViewModel` already carries the dispatcher seam this project uses for a probe a test must drive step by step
(`ioDispatcher`, `BasemapViewModel.kt:95-98`). The fix adds the second half of that seam beside it:

```
internal var mainDispatcher: CoroutineDispatcher = Dispatchers.Main.immediate
```

`.immediate` so a publish made on the main thread (the button paths, `download()`, `downloadRepositoryBasemap()`'s
first write) does not queue behind itself; a test may replace the seam exactly as it replaces `ioDispatcher`.

## D2 Two helpers, because one of the callers is not a coroutine

```
private suspend fun publish(transform: (BasemapUiState) -> BasemapUiState)
private fun publishFromCallback(transform: (BasemapUiState) -> BasemapUiState)   // launches on mainDispatcher
```

`publish` is the `withContext(Dispatchers.Main)` hop the guideline names, used inside the two probe bodies and the
install body, which are coroutines on `ioDispatcher`. `publishFromCallback` exists because `MapDownloadListener`'s
`onProgress`/`onComplete`/`onError` are plain callbacks on the native download's own thread and cannot suspend; they
launch the write on `mainDispatcher` through `viewModelScope`. A lost ordering between two progress ticks is harmless
(the value is absolute, not incremental); the completion and error ticks keep their order because they are launched
from the same thread.

## D3 What is *not* restructured

The obvious alternative — `viewModelScope.launch { withContext(ioDispatcher) { … } }`, publishing on the launch's own
main context — was rejected: `BasemapViewModelTest` and `BasemapSourceSelectionTest` drive the probe by replacing
`ioDispatcher` with the test scheduler and calling `refresh()` from the test body; moving the launch to the main
dispatcher would make every probe wait on a `Dispatchers.Main` the JVM tests only have through `MainDispatcherRule` and
would change the timing of a dozen passing cases. The seam keeps the launch where it is and moves only the write.

## D4 The publishes left alone

`download()` (`:227`) and `downloadRepositoryBasemap()` (`:242`) write `_uiState` before they launch, on the caller's
thread, which is the main thread (a button's `onClick`) — wrapping them in a hop would make them asynchronous with no
gain and would break the tests that assert the "downloading" row immediately after the call.

## D5 Evidence

- Red: the scan's own log, quoted in the proposal and copied to the item's directory as `ci-failed.log`.
- The guard: `BasemapSourceSelectionTest#theProbesResultIsPublishedOnTheMainDispatcher` counts the hops the probe's
  publish makes through the `mainDispatcher` seam — a publish that skipped the seam counts zero.
- Green: the guard, `BasemapSourceSelectionTest` and `BasemapSectionComposeTest` (the red case's class).
- **Residual**: the guard is not yet proven against a reverting mutation (a logged revert-check would have had to
  leave the mutated file in the tree for a run, and the session's budget ended first). Recorded unchecked in
  `tasks.md` §3.2, so the next round owns it.
