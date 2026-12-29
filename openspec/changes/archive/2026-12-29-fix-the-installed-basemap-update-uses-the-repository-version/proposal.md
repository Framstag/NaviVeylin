# Fix: the installed basemap Update uses the repository's published version

## Why

**Observed.** Issue #1791: with an installed basemap and a repository source publishing a newer basemap
version, the basemap row shows Update (`basemap-ui`), and tapping it does nothing.

**Cause.** `BasemapSection` wires the installed branch's Update button to `viewModel.update()`
(`app/src/main/java/com/naviveylin/platform/mapmanager/BasemapSection.kt:153`). `update()`
(`app/src/main/java/com/naviveylin/platform/mapmanager/BasemapViewModel.kt:375`) takes
`_uiState.value.variants.firstOrNull()` and returns when the list is empty. The repository probe
`refreshFromRepository` publishes the new version in `repositoryVersion`
(`app/src/main/java/com/naviveylin/platform/mapmanager/BasemapViewModel.kt:63`) and never fills
`variants`, so the action returns immediately. Even with a non-empty provider archive list, `update()`
would take `download(latest)` — the shipped provider's tar.gz path — instead of the repository install
path `downloadRepositoryBasemap(version)` (`app/src/main/java/com/naviveylin/platform/mapmanager/BasemapViewModel.kt:253`).

- **root cause** — one sentence: `BasemapViewModel.update()` always selects a shipped-provider tar.gz
  archive from `variants`, which a repository source never populates, instead of routing a repository
  source to `downloadRepositoryBasemap(repositoryVersion)`.
- **red test** — `BasemapSourceSelectionTest#repositoryInstalledBasemapUpdateInstallsThePublishedVersion`
  (`app/src/test/java/com/naviveylin/platform/mapmanager/BasemapSourceSelectionTest.kt:218`). On HEAD it
  fails with `AssertionError: the update action starts a download` (`tests="1" failures="1"`,
  `evidence/red-basemap-update.xml`, 2026-12-29T09:57:27.100Z); with the change the class passes
  (`tests="11" failures="0"`, `evidence/green-basemap-update.xml`, 2026-12-29T09:58:23.479Z).
- **owning requirement** — `openspec/specs/basemap-ui/spec.md`, "Provide basemap download/update control".
- **route** —
LOOP-ROUTE: guidelines/Design.md §3
- **surface** — 1 production file (`BasemapViewModel.kt`, `update()` rerouted) and 1 test file
  (`BasemapSourceSelectionTest.kt`, 1 case added). Counted with
  `tools/look.sh 'fun update\\(\\)' --path app/src/main`: `update()` has one definition and one caller
  (`BasemapSection.kt:153`).
- **scope** — phone map manager basemap section; the provider's archive flow is unchanged.
- **additive / rollback** — additive behaviour for repository sources only; revert the `update()` hunk
  to restore the previous path.
