# Tasks — #1024, the basemap state is published on the main dispatcher

## 1. The seam (`app/src/main/java/com/naviveylin/ui/mapmanager/BasemapViewModel.kt`)

- [x] 1.1 `mainDispatcher` (`internal var`, `Dispatchers.Main.immediate`) stands beside `ioDispatcher` (`:99`,
      `:108`), and its doc comment names the exception the scan reported and issue #1024, so the next reader
      learns why the field exists.
      Verification: `BasemapSourceSelectionTest#theProbesResultIsPublishedOnTheMainDispatcher` reads the
      state before and after the main dispatcher runs.
- [x] 1.2 `publish(transform)` (`:111`) is `withContext(mainDispatcher) { _uiState.value = … }` and
      `publishFromCallback(transform)` (`:116`) is `viewModelScope.launch(mainDispatcher) { … }` — one for
      suspend callers, one for the native listener's non-coroutine callbacks.
      Verification: the probe (`:169`), the repository manifest (`:198`) and the install's outcome (`:295`,
      `:300`, `:304`, `:399`) call `publish`; the install's progress (`:274`) and the listener's two
      callbacks (`:327`, `:334`) call `publishFromCallback`.
- [x] 1.3 The three writes left direct (`:249`, `:264`, `:408`) are the UI entry points `download`,
      `downloadRepositoryBasemap` and the error clear, which run on the main thread; the change states in
      `design.md` why they are not rerouted.
      Verification: `tools/look.sh '_uiState.value =' --path app/src/main` → 5 hits in this file: the two
      helpers and those three.

## 2. The cases (`app/src/test/java/com/naviveylin/ui/mapmanager/BasemapSourceSelectionTest.kt`)

- [x] 2.1 `StandardTestDispatcher(TestCoroutineScheduler())` gives the probe's worker a scheduler of its own.
      `StandardTestDispatcher()` would have taken `Dispatchers.Main`'s scheduler (the rule's), so one
      `advanceUntilIdle` would have run worker and main together and a case could not see the hop at all —
      that is why the first version of the case was green-or-red for the wrong reason.
      Verification: the case asserts the state is *unchanged* after the worker's scheduler has run and
      carries the probe's result only after `mainDispatcherRule.dispatcher.scheduler.advanceUntilIdle()`.
- [x] 2.2 The shared helper is `viewModel(activeSource, io: CoroutineDispatcher = mainDispatcherRule.dispatcher)`
      (`:314`), and it hands `io` to `SettingsStorage`, `HttpUrlFetcher` and the ViewModel's `ioDispatcher`,
      so a case can put the probe's work on its own scheduler without touching the rest of the fixture.
      Verification: the eight existing cases still pass with the default (`tests="10" failures="0"`).
- [x] 2.3 Revert-check: the production file was restored to HEAD (`git show HEAD:… > BasemapViewModel.kt`,
      i.e. the two helpers and the nine hops removed), the two cases failed
      (`tests="10" failures="2"`, `evidence/red-on-head-BasemapSourceSelectionTest.xml`), the file was
      restored byte-for-byte from the copy taken before the mutation, and both cases passed again
      (`tests="10" failures="0"`, `evidence/green-BasemapSourceSelectionTest.xml`).
      Verification: both XMLs are in `evidence/`, and they are the two runs described.

## 3. The class the scan failed on

- [x] 3.1 `BasemapSectionComposeTest` — the class the scan reports
      (`installedShowsDeleteButton`, `CalledFromWrongThreadException`) — passes with the change in both
      flavours' unit-test task: `tests="5" failures="0" errors="0"`
      (`evidence/green-BasemapSectionComposeTest.xml`).
      Verification: the XML carries the class's five cases with no failure.

## 4. Gate

- [x] 4.1 The project's gate ran once over the completed tree and its tally is the report's `LOOP-GATE`
      line; the XMLs it cites were copied into `evidence/` as they were produced.
      Verification: `LOOP-GATE:` is the last line of the gate log, and every `tests="…"` quoted in this
      change resolves to a file under `evidence/`.
