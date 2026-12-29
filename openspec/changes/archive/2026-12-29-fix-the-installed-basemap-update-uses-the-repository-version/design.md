# Design — the installed basemap Update uses the repository's published version

## Root cause

`BasemapViewModel.update()` (`app/src/main/java/com/naviveylin/platform/mapmanager/BasemapViewModel.kt:375`)
reads `_uiState.value.variants.firstOrNull()` and returns when it is null. `refreshFromRepository`
(`app/src/main/java/com/naviveylin/platform/mapmanager/BasemapViewModel.kt:169`) fills only
`repositoryVersion` (declared at `:63`), never `variants`; a repository source therefore offers Update
(`updateAvailable == true`) but `update()` finds no variant and does nothing. If variants were present,
the same branch would call `download(latest)`, the shipped provider's tar.gz path, which a repository
source must not use (`basemap-download` — "A tar.gz archive is not used by a repository source").

## The single fix

In `BasemapViewModel.update()`, when `state.sourceIsRepository`, take `state.repositoryVersion` and call
`downloadRepositoryBasemap(version)` — the existing repository install path
(`app/src/main/java/com/naviveylin/platform/mapmanager/BasemapViewModel.kt:253`). Otherwise keep the
provider path: `variants.firstOrNull()` then `download(latest)`. A repository source with no
`repositoryVersion` still returns without starting a download.

## Blast radius

`BasemapViewModel.update()` only. The provider archive flow, the UI wiring in `BasemapSection`, and the
repository download/install path are unchanged.

## Rollback

Revert the `update()` hunk in `BasemapViewModel.kt`; the new case then fails as it did on HEAD.

## Alternatives eliminated

- Calling `downloadRepositoryBasemap` from `BasemapSection` — the UI already has one Update button wired
  to `viewModel.update()`, and the ViewModel owns the source routing; a UI-side branch would leave the
  ViewModel entry point broken for any other caller.
- Populating `variants` from the repository manifest — `variants` is the provider's archive listing
  contract (`basemap-download`: no tar.gz archive is treated as a basemap), and the repository version is
  already carried by `repositoryVersion`.
