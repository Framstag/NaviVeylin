# Design — the basemap state is published on the main dispatcher

## Root cause

`BasemapViewModel` owns one `MutableStateFlow<BasemapUiState>` and assigned it wherever the work happened
to run. Three of those places are not the main thread: the probe coroutine on `ioDispatcher`
(`app/src/main/java/com/naviveylin/ui/mapmanager/BasemapViewModel.kt:142`), the repository install's
progress/outcome coroutine on `ioDispatcher` (`:267`), and the native download listener, whose
`onProgress`/`onComplete` are called by the download service on its own thread (`:323`). A `StateFlow`
applies its snapshot on the thread that writes it, so `BasemapSection` — which reads the state while it
composes — was recomposed from an IO or listener thread, and the view hierarchy was touched from there:
`CalledFromWrongThreadException` (`BasemapSectionComposeTest > installedShowsDeleteButton`, issue #1024).

## The single fix

One seam, next to the one the class already had for IO (`BasemapViewModel.kt:99`):

- `mainDispatcher: CoroutineDispatcher = Dispatchers.Main.immediate` (`:108`) — the same injectable-field
  shape as `ioDispatcher`, so a case can replace it;
- `publish(transform)` (`:111`) — `withContext(mainDispatcher) { _uiState.value = transform(_uiState.value) }`
  for callers that are already in a coroutine (the probe, the install);
- `publishFromCallback(transform)` (`:116`) — `viewModelScope.launch(mainDispatcher) { … }` for the native
  listener's callbacks, which are not coroutines and may run on any thread.

Nine write sites were rerouted: `:169`, `:198`, `:295`, `:300`, `:304`, `:399` through `publish`; `:274`,
`:327`, `:334` through `publishFromCallback`. The three writes left direct (`:249`, `:264`, and the error
clear) are the ViewModel's UI entry points, which run on the main thread; making them asynchronous would
change when the download control disappears, which is not what the scan reported.

## Blast radius

`BasemapViewModel` only. Its three entry points keep their synchronous state change, so
`BasemapSourceSelectionTest`'s eight existing cases and `BasemapSectionComposeTest`'s five are unchanged in
what they assert; the only behavioural difference is *which thread* applies a state a worker produced, and
*when* that state becomes visible (one main-dispatcher hop later — the state the section renders is the
state it renders next frame in both worlds). The Android Auto surface reads the same flow and inherits the
fix.

## Rollback

Delete the two helpers, the field and the nine call sites' hop, i.e. restore `_uiState.value = …` at those
nine places; nothing else in the tree names `mainDispatcher`. The cases that prove the rule
(`BasemapSourceSelectionTest#theProbesResultIsPublishedOnTheMainDispatcher`,
`#theDownloadCompletionsStateIsPublishedOnTheMainDispatcher`) go red on that revert, which is the
revert-check recorded in `tasks.md`.

## Alternatives the evidence eliminated

- **Fix in the consumer** (`BasemapSection` collects on a main dispatcher): the write still lands on the
  worker thread and the snapshot still applies there; a collector would only move the crash, and the Auto
  surface reads the same flow.
- **`@Volatile` / synchronised state**: ordering is not the defect — the *thread that applies the snapshot*
  is. The exception survives any amount of memory visibility.
- **`Handler(Looper.getMainLooper()).post { … }`**: a second threading vocabulary beside the coroutine one,
  with no way for a case to replace it; `viewModelScope` is already the main-confined scope this ViewModel
  owns.
- **Only fix the probe** (the path the scan's stack suggests): the listener's `onComplete` writes the same
  state from the service thread and would have kept the race alive; the two cases exist so the second path
  cannot be forgotten.

## Open decisions

None — the change has one mechanism, one seam and no trade-off the owner has to answer.
