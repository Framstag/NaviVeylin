# Tasks — the basemap state is published on the main thread

- LOOP-ROUTE: guidelines/BuildEvidence.md §4d

## 1. The seam and the publish

- [x] 1.1 `BasemapViewModel.mainDispatcher` beside `ioDispatcher`, defaulting to `Dispatchers.Main.immediate`.
- [x] 1.2 `publish` (suspend, `withContext(mainDispatcher)`) and `publishFromCallback`
      (`viewModelScope.launch(mainDispatcher)`) as the ViewModel's only two ways to write `_uiState` off the main thread.

## 2. The sites that take it

- [x] 2.1 The source probe (`refresh`) and the repository probe (`refreshFromRepository`) build their state and publish
      it.
- [x] 2.2 The repository install's progress, completion, cancellation and failure rows.
- [x] 2.3 The shipped provider's `MapDownloadListener`: progress and completion (the error row is `refresh()`'s).
- [x] 2.4 The delete's failure row. The two publishes on the caller's main thread (`download()`,
      `downloadRepositoryBasemap()`'s first write) stay as they are.

## 3. The guard

- [x] 3.1 `BasemapSourceSelectionTest#theProbesResultIsPublishedOnTheMainDispatcher`: the view model's
      `mainDispatcher` replaced by a dispatcher that counts its hops — a probe may not publish without going
      through it.
- [ ] 3.2 Red on the unfixed revision. **Not run**: the mutation would have to stand in the tree to be logged, and
      this session's budget ended before a run could be spent on it. The red this item started from is the scan's own
      failure (proposal, and the item's `ci-failed.log`); the guard is unproven against the reverting mutation.

## 4. Verification

- [x] 4.1 `BasemapSourceSelectionTest` and `BasemapSectionComposeTest` green (the class of the failed scan case).
- [x] 4.2 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-basemap-state-is-published-on-main --root .`
      clean, with the run copied to `evidence/evidence-check.log`.
- [x] 4.3 The project's gate (`./tools/loop/gate.sh`) run once, its line quoted.
