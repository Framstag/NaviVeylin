# Design — the map source settings leave the Map Manager

## Open decisions

none

## Context

See `proposal.md` — Why. Current state the design builds on:

- `SourceSelector` is composed as the first item of `MapManagerScreen` (`platform/mapmanager/MapManagerScreen.kt:174`,
  `:447`), with its state and actions in `MapManagerViewModel`: `refreshSources`,
  `updateRepositoryUrlDraft`, `testRepositoryUrl`, `selectSource`, `confirmSourceSwitch`,
  `cancelSourceSwitch`, `applySourceSwitch` (`MapManagerViewModel.kt:620-780`). `applySourceSwitch`
  deletes the other source's maps through `MapSourceSwitchUseCase` + `MapSourceSwitcher`, calls
  `basemapRegistrar.apply`, `mapUpdates.onSourceSwitched()` and `settingsStorage.update { ... }`.
- Persisted fields `mapSourceKind` and `mapRepositoryUrl` live in `AppSettings` (`settings/SettingsStorage.kt:69`,
  `MapSourceSettings.kt`); `SettingsRegistryTest` currently names them in `fieldsWithoutARow`.
- The settings surface is registry-driven (`ui/settings/SettingsRegistry`, `SettingSpec`,
  `SettingsSurfaceHost`, `SettingsSurfaceState`, `SettingsController`). `SettingControl` already supports
  sub-surfaces: `SELECT` opens an options sheet and `COLOR` opens a colour sheet
  (`SettingsSurface.kt:536`, `:704`). `SettingsSurfaceHost` is hosted on the map screen and the start screen.
- The car has its own `PreferencesScreenMapper` in `:auto`; the new row is phone-only and does not enter
  the car's mapper.
- `MapUpdates` (`mapsource/MapUpdates.kt:57`) shows the project pattern for a process-scoped singleton
  with its own `CoroutineScope`, injected `ioDispatcher` for tests, and a fault handler.

## Goals / Non-Goals

**Goals:**

- One home for map source configuration: the Karte settings topic, as a row that opens a source editor.
- Map Manager keeps the source visible (read-only) and links to the same editor; it keeps the refresh action.
- The source editor and Map Manager share one controller; source writes go through `SettingsController`.
- No persisted-field rename or migration; no native change; no car change.

**Non-Goals:**

- Redesigning the Map Manager tree, downloads, updates, basemap or leaf probes.
- Adding a new settings topic or changing the four-topic root.
- Moving map source configuration to the car or adding car map management.
- Changing the repository protocol, its index schema or the source-switch deletion rules.

## Decisions

### D1 — Settings Karte row + source editor sheet; Map Manager keeps a read-only row

Alternatives:
- **(a) Keep `SourceSelector` in Map Manager behind a gear/collapsible section**: smallest diff, but the
  rare configuration stays on the frequent screen and the persisted source setting still has no settings
  home, contradicting `settings-surface` — "Every persisted phone setting is editable from the surface".
- **(b) Dedicated full-screen "Map source" route reached from settings and the Map Manager**: more room
  for the URL field, but adds a navigation surface and risks `settings-taxonomy` "no page below the root
  opens another category page".
- **(c) Karte row + source editor sheet (chosen)**: the row sits under a new "Map data source" section of
  `SettingsTopic.MAP`; tapping it opens a `ModalBottomSheet` (same pattern as `SELECT`/`COLOR`). Map Manager's
  top provider row becomes read-only source text + `Change` + `Refresh`; `Change` opens the same editor sheet.

Chosen (c). It fits the existing settings taxonomy, keeps one home for the source value, and keeps the
Map Manager's section order (`map-download-ui` — "Section ordering") intact: the provider row remains first.

### D2 — A `SettingControl.MAP_SOURCE` row, not a non-registry composable

Alternatives:
- **(a) Reuse `SettingControl.SELECT`**: the repository URL is free text with an async test action and a
  destructive switch confirmation — no finite option list expresses that.
- **(b) Render a bespoke composable on the Karte page outside `SettingsRegistry`**: breaks "adding a setting
  is one table entry", leaves the row outside `SettingsSurfaceTest`/`SettingsSurfaceRowsTest` projections,
  and reopens the field-to-row coverage gap in `SettingsRegistryTest`.
- **(c) Add `SettingControl.MAP_SOURCE` (chosen)**: `SettingSpec` gains the row kind; `SettingsSurface`
  routes its click to the source editor sheet, like `SELECT`/`COLOR`. `read` returns a display string for the
  active source; `write` is the identity transform because the sheet owns the transactional edit through the
  controller (documented on the kind and the row, and the `SettingSpec` "no null write" KDoc is kept).

Chosen (c). `SettingsRegistryTest`'s field classification moves `mapSourceKind` and `mapRepositoryUrl` from
`fieldsWithoutARow` to the new `map-source` row key; both fields persist through the editor's controller
writes, not the row's identity `write`.

### D3 — `MapSourceSettingsController` is a process-scoped singleton in `ui.settings`

Alternatives:
- **(a) Keep the state/actions in `MapManagerViewModel` and expose them to the settings sheet**: the sheet
  would depend on a Map Manager ViewModel, the switch would be cancelled by `viewModelScope` when either
  screen closes, and two state holders would show the editor differently.
- **(b) Move only the composable, keep `MapManagerViewModel` as the state owner**: same cancellation and
  ownership problem; Map Manager would still own source configuration.
- **(c) New `MapSourceSettingsController` (chosen)**: a `@Singleton` in `com.naviveylin.ui.settings` beside
  `SettingsController`, shaped like `MapUpdates`: one `StateFlow<MapSourceEditorState>` (sources, active
  source, repository URL draft, reveal flag, test outcome, testing flag, pending switch plan/target, error)
  and actions `refresh`, `updateRepositoryUrlDraft`, `testRepositoryUrl`, `selectSource`,
  `confirmSourceSwitch`, `cancelSourceSwitch`. `applySourceSwitch` moves here together with the
  directory-unregister helper (`MapDownloadManager.deleteMap` + maps-root tree removal) and calls
  `basemapRegistrar.apply`, `mapUpdates.onSourceSwitched()` and `SettingsController.update { ... }`.

Chosen (c). The write goes through `SettingsController` as the one writer (the current direct
`settingsStorage.update` in `MapManagerViewModel` is removed), so the settings surface and map screen see
the same document. `MapManagerViewModel` injects the controller, reads `activeSource` from its state, and
observes source changes to clear its listing/leaf/update state and call `refreshInstalledMaps`/listing
refresh (replacing the switch-reset logic currently inside `applySourceSwitch`). `MapManagerViewModel` keeps
downloads, updates, basemap and leaf probing.

### D4 — One `MapSourceEditorSheet`, opened from both hosts

Alternatives:
- **(a) Host `SettingsSurfaceHost` on `MapManagerScreen` and deep-link it to a stateful source page**: the
  settings surface would become reachable as a nav-hosted overlay with a return-origin state; heavier state
  machine and crosses `settings-surface`'s "map screen's modal overlay" wording.
- **(b) Navigate back to the map and open settings from the Map Manager**: preserves one host but loses the
  Map Manager's scroll position and adds two navigation hops.
- **(c) A reusable `MapSourceEditorSheet` composable in `ui.settings` (chosen)**: the Karte row composes it
  inside `SettingsSurfaceHost`; `MapManagerScreen` composes the same sheet behind a local `showSourceEditor`
  flag from its `Change` link. Visibility is local per host; state and actions come from the shared
  `MapSourceSettingsController`, so the two entries cannot drift.

Chosen (c). The settings surface stays one full-height overlay with its three existing entry points; the
source editor sheet is a shared sub-surface, not a second settings surface.

### D5 — Read-only provider row keeps its position and refresh

The provider row continues to be the first item of the Map Manager scroll column. It renders the active
source's display text (built-in provider name or repository base URL) as read-only text, a `Change` action
and the existing `Refresh` action. Active-downloads/search/loading/error placement rules in
`map-download-ui` remain satisfied; the interactive `SourceSelector` composable is removed from
`MapManagerScreen` and its editor controls move to `MapSourceEditorSheet`.

## Threading and lifecycle

- `MapSourceSettingsController` owns a process-lifetime `CoroutineScope(SupervisorJob() + ...)` with a fault
  handler, like `MapUpdates`: all test fetches, switch planning, directory deletion and settings writes run
  on an injectable `ioDispatcher` (default `Dispatchers.IO`); the scope is never cancelled by a screen closing.
  UI collects its `StateFlow` on the main thread (`collectAsState`).
- A switch is guarded by a `Mutex` so a double confirm cannot run two deletions; `SettingsController.update`
  keeps serialized read-modify-write.
- `MapManagerViewModel` observes the controller's active source in `viewModelScope` (main) and does its
  existing listing/refresh work on its own `ioDispatcher`; no native call runs on the main thread.
- The editor sheet's visibility is Compose-local and disappears with its host; no resource is held open.

## Risks / Trade-offs

- [Switch from settings while Map Manager is alive on the back stack leaves stale listing] → `MapManagerViewModel`
  collects the controller's `activeSource` and resets listing/leaf/update state on change; the existing
  source-switch reset cases move to cover the controller observer path.
- [Two writers can make `SettingsController.settings` stale] → remove `MapManagerViewModel`'s direct
  `settingsStorage.update` calls; all source writes go through `SettingsController.update`.
- [Process-scoped controller outlives a closed sheet mid-deletion] → the switch runs on the controller's
  scope and completes; the sheet reopening shows the resulting state; the Mutex refuses a second concurrent
  switch.
- [`MAP_SOURCE` row's identity `write` looks meaningless] → KDoc on `SettingControl` and the row states the
  sheet owns the edit; `SettingsRegistryTest`'s field-to-row map records the controller-backed relation.
- [Existing Map Manager tests construct `MapManagerViewModel` and drive source methods] → move source-editor
  cases to `MapSourceEditorTest`/`MapSourceSettingsControllerTest` and keep the Map Manager row/list cases.

## Migration Plan

No data migration: `mapSourceKind` and `mapRepositoryUrl` keep their stored format. Ship as a normal app
update. Rollback: revert the change; the persisted document and the existing Map Manager source path remain
valid.

## Verification

- Unit cases named in the spec deltas: `MapSourceEditorTest` (row/editor controls, URL input/format,
  unencrypted notice, test outcome, remembered URL, switch confirmation/persistence),
  `SettingsSurfaceRowsTest` (Karte row names source, row phone-only, every Karte row),
  `MapSourceSettingsControllerTest` (plan/confirm/cancel switch, one-writer persistence, controller-scope
  completion), `MapManagerSourceRowTest` (read-only row, refresh from active source, Change link),
  `SettingsRegistryTest` (field classification and registry invariants).
- Gradle: focused phone unit suites via `run-tests` for the touched classes, then the gate per
  `guidelines/Build.md` §2 before archive (no native/auto scope).
- On-device (phone emulator, `device-check`): open Karte, see "Map data source"/"Map source" row; open the
  source editor, enter a test URL and see the outcome; confirm a switch and see the Map Manager provider row
  update; open the editor from the Map Manager's `Change` link and verify back returns to the Map Manager.
  Measure the sheet's visible bounds and the provider row's text via UI dump geometry; screenshot the Karte
  row and editor sheet and verify with `pixel-check` that the row label and sheet are not clipped. These are
  observable UI properties, so the device task records the dump geometry/screenshot verdict, not a visual
  impression.
