# Group 3.2 — dark mode and the ambient-light sensitivity join the Karte topic

Worked by tracker item #939 ("The Karte topic holds the dark-mode row and its ambient-light
sensitivity"), the second slice of group 3 (#900 recut group 3 into four slices). The change stays
unarchived: groups 3.1, 3.3–3.5 and 4–8 still carry work.

## What landed

| file | the edit |
|---|---|
| `ui/settings/specs/MapTopic.kt` | `dark-mode` as a `CHOICE` of Off/On/Automatic and `ambient-light-sensitivity` as a `CHOICE` of Off/High/Medium/Low, both in the map presentation section; the sensitivity row's `enabled` is `darkMode == AUTOMATIC`, so an inapplicable row leaves its section with it |
| `ui/settings/SettingsSurface.kt` | a `CHOICE` row's option is a `selectable` target carrying `Role.RadioButton` and its selected state, with the inner `RadioButton` decorative — the whole option line is the tap target (design D5) |
| `ui/map/MapCanvasViewModelSettings.kt` | `followSurfaceWrites` hands a surface-written `darkMode` and `ambientLightSensitivity` to `DarkModeController`, so the row applies to the running map instead of only after a restart |
| `res/values/strings.xml` | `settings_help_dark_mode`, `settings_help_ambient_light` |
| `guidelines/UIPhoneMap.md` | §7's row rules name the `CHOICE` kind and both new cases |
| test sources | `SettingsSurfaceTest` +2 cases and the `choiceOf` helper; `MapCanvasViewModelDarkModeTest` +1 case |

Scope: `dark-mode` is `SHARED` — the value crosses to the car through
`data/AutoSettingsMapping.kt:19,45` — so it carries no surface icon (spec: `settings-taxonomy` — "A
surface-specific row is marked, a shared row is not"). `ambient-light-sensitivity` is `PHONE`: no
`AutoSettings` field carries it (`core/AutoSettings.kt:11-51`), and the sensor it configures is the
phone's own.

## The cases

```
SettingsSurfaceTest#theDarkModeRowListsThreeValues
SettingsSurfaceTest#theSensitivityRowIsOmittedUnlessDarkModeIsAutomatic
MapCanvasViewModelDarkModeTest#aSurfaceWriteReachesTheDarkModeController
```

## Red on HEAD

`SettingsSurfaceTest-red-on-HEAD.xml` — the two surface cases run against the base's production code
before the rows were added: `tests=19 failures=2`, `timestamp="2026-11-20T21:02:41.925Z"`, both with
`Expected exactly '1' node but could not find any node that satisfies: (TestTag = 'settings-row-dark-mode')`.

## Revert-check — three mutations, one per invariant, each restored exactly

| invariant | mutation | red | restore |
|---|---|---|---|
| the topic holds the dark-mode row | `MapTopic.kt`: `key = "dark-mode"` → `key = "dark-mode-mutated"` | `tests=19 failures=2`, `theDarkModeRowListsThreeValues`: `could not find any node … (TestTag = 'settings-row-dark-mode')`, `21:16:02Z` — `red-mutation-dark-mode-row-missing.xml` | `cmp` against the saved copy: identical |
| the sensitivity row is omitted unless Automatic | `MapTopic.kt`: `enabled = { settings -> settings.darkMode == DarkModePreference.AUTOMATIC }` → `enabled = { _ -> true }` | `tests=19 failures=1`, `theSensitivityRowIsOmittedUnlessDarkModeIsAutomatic`: `assertDoesNotExist … found '1' node (TestTag = 'settings-row-ambient-light-sensitivity')`, `21:16:34Z` — `red-mutation-sensitivity-always-enabled.xml` | `cmp`: identical |
| a surface write reaches the controller | `MapCanvasViewModelSettings.kt`: `restorePreference(settings.darkMode)` → `restorePreference(…DarkModePreference.AUTOMATIC)` | `tests=10 failures=1`, `aSurfaceWriteReachesTheDarkModeController`: `expected:<ON> but was:<AUTOMATIC>`, `21:17:07Z` — `red-mutation-surface-write-not-forwarded.xml` | `cmp`: identical |

`grep -c` for each mutated text after the restore: `0`.

## Green, after every restore

```
TEST-com.naviveylin.ui.settings.SettingsSurfaceTest.xml           tests=19 failures=0 errors=0   (2026-11-20T21:19:31.452Z)
TEST-com.naviveylin.ui.map.MapCanvasViewModelDarkModeTest.xml     tests=10 failures=0 errors=0   (2026-11-20T21:19:31.758Z)
TEST-com.naviveylin.ui.settings.SettingsRegistryTest.xml          tests=4  failures=0 errors=0   (2026-11-20T21:20:02.605Z)
```

`:app:testMobileDebugUnitTest`, `-PforceTests --no-build-cache`, mobile only: the delta touches no
`app/src/automotive/**` source, flavor manifest, resource or native input, so the automotive suite runs
the same class set (guidelines/Build.md §4).

## The structural checks this delta's doc edit owes

```
tools/check-doc-routes.sh   exit 0 — "all 356 section references resolve, all 8 skill references resolve"
tools/check-doc-values.sh   exit 0
```

The change's remaining gate checks are the gate child's, not this item's: the run deferred the gate.
