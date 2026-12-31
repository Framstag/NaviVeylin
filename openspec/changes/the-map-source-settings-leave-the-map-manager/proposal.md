# The map source settings leave the Map Manager

## Why

The repository source configuration — provider choice, base URL, test action, unencrypted notice and the
switch confirmation — is the first row of the Map Manager screen (`platform/mapmanager/MapManagerScreen.kt:174`),
the screen a user opens to download maps. Configuring a source is a once-in-a-lifetime act; downloading maps
happens far more often, so the rare configuration crowds the frequent task. At the same time the source is a
persisted phone setting (`mapSourceKind`, `mapRepositoryUrl`), yet it is the one persisted phone setting that
cannot be edited from the settings surface — the surface whose spec already requires every persisted phone
setting to be editable there (`settings-surface` — "Every persisted phone setting is editable from the
surface").

## What Changes

- **MOVE the source editor out of the Map Manager into the settings surface**: a new row "Map source" in a
  new "Map data source" section of the Karte topic (`SettingsTopic.MAP`) opens the source editor sheet. The
  sheet carries the existing provider chips, repository URL field, test action, unencrypted notice, test
  outcome and the source-switch confirmation dialog.
- **SLIM the Map Manager's top row** to a read-only source line naming the active source, a `Change` link that
  opens the source editor sheet directly, and the existing `Refresh` action. The provider chips, URL field,
  test action and switch dialog leave the screen.
- **SEPARATE the source-configuration state from the download state**: extract the source editor's state and
  actions from `MapManagerViewModel` into a shared controller (`MapSourceSettingsController`) that the
  settings sheet and the Map Manager both read. Writes go through `SettingsController` as the one writer; the
  Map Manager observes the active source and resets its listing/update state on a switch.
- **ADD a `SettingControl` kind for the source editor row** (`MAP_SOURCE`, custom sheet) — the existing
  `SWITCH`/`SLIDER`/`CHOICE`/`SELECT`/`COLOR` controls cannot express a free-text URL with an async test and a
  destructive switch confirmation.
- **No persistence change**: `mapSourceKind` and `mapRepositoryUrl` keep their stored names and meanings.
- **No native change**: no JNI or submodule change; the app's bridge stays untouched.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `map-source-selection`: the repository URL field, its format hint, the test action and the unencrypted
  notice move from the Map Manager to the settings source editor; switching source still asks before deleting,
  and the selection still persists. The requirement "An unencrypted repository source is marked as such" and
  "The repository URL field is presented as URL input with its format shown" change their surface; the
  editor's requirements gain the settings-surface row.
- `map-download-ui`: "Provider selection and refresh" becomes the Map Manager's read-only source row, the
  `Change` link into the source editor and the `Refresh` action; the interactive provider selection, URL
  field and test action are no longer on this screen. The top row keeps its position in the section order.
- `settings-surface`: adds the map source row on the Karte topic and its source editor sheet, and lists the
  source among the persisted settings the surface exposes. The source row is phone-only.

`settings-taxonomy` is unchanged: the settings root still holds the same four topics, and the Map Manager
stays a screen of its own. The new row edits a stored value (`mapSourceKind`, `mapRepositoryUrl`), not a
pointer at the Map Manager.

## Impact

- **Guidelines**: `guidelines/UIPhone.md` §20 (phone settings surface — add the map source row and its
  editor to the one-surface rule); `guidelines/UIPhoneMap.md` where the provider row is described.
- **`:app`**:
  - `platform/mapmanager/MapManagerScreen.kt` (remove `SourceSelector` and the provider chips/URL/test UI;
    add read-only source row + `Change` link + `Refresh`; keep the rest of the sections unchanged).
  - `platform/mapmanager/MapManagerViewModel.kt`, `MapManagerTypes.kt` (remove source-editor state and
    actions; keep listing, downloads, updates, leaf probes; observe the active source through the shared
    controller).
  - `mapsource/` (new `MapSourceSettingsController` beside `MapSourceRegistry`, `MapSourceSwitcher` and
    `MapSourceSwitchUseCase`; move the switch plan/apply/unregister orchestration here).
  - `ui/settings/SettingSpec.kt`, `SettingsSurface.kt`, `SettingsSurfaceState.kt`, `SettingsController.kt`,
    `specs/MapTopic.kt` (new `MAP_SOURCE` control, source editor sheet, Karte row/section, deep-open action
    for the Map Manager's `Change` link).
  - `ui/MapManagerHost.kt` / `NavGraph.kt` wiring so the Map Manager hosts `SettingsSurfaceHost` and can open
    the source editor directly.
  - `res/values/strings.xml`, `res/values-de/strings.xml` (row label, section title, source row strings;
    reuse existing source-editor strings).
  - Tests: `SettingsSurfaceRowsTest`, `SettingsRegistryTest`, `MapTopicTest`, new source-editor and
    source-row cases; move source-switch cases from `MapManager*Test` to the new controller/sheet cases.
- **`:auto`**: none. The car's preferences mapper is untouched; the new row is `PHONE`-scoped.
- **`:core`**: none.
- **Nature**: additive UI relocation, no breaking change, no data migration. Rollback: revert the change; the
  persisted fields and the Map Manager's existing source refresh path are unchanged.

surface: 1 phone screen (`MapManagerScreen`), 1 new source controller, 1 settings row + sheet (`SettingsSurface`,
`MapTopic`), 1 new control kind — tests counted with `grep -hc '^#### Scenario:' openspec/changes/the-map-source-settings-leave-the-map-manager/specs/*/spec.md`.
